#!/bin/bash
set -e

echo "========================================================="
echo " Starting Patient Management Microservices"
echo "========================================================="

# Ensure modern Node.js is on PATH for CDK/JSII
if [ -d "$HOME/.nvm/versions/node/v22.22.0/bin" ]; then
    export PATH="$HOME/.nvm/versions/node/v22.22.0/bin:$PATH"
fi

echo "1. Starting Native Infrastructure (Postgres, Redis, Kafka, LocalStack)..."
docker compose up -d

echo -n "2. Waiting for LocalStack to be fully ready..."
MAX_WAIT_SECONDS=120
ELAPSED_SECONDS=0
SLEEP_INTERVAL=3

until curl -s http://localhost:4566/_localstack/health > /dev/null; do
    if [ "$ELAPSED_SECONDS" -ge "$MAX_WAIT_SECONDS" ]; then
        echo -e "\nError: LocalStack initialization exceeded the ${MAX_WAIT_SECONDS}-second timeout threshold."
        exit 1
    fi
    echo -n "."
    sleep "$SLEEP_INTERVAL"
    ELAPSED_SECONDS=$((ELAPSED_SECONDS + SLEEP_INTERVAL))
done
echo " Ready!"
sleep 5 # Extra buffer to ensure all services are ready

echo "3. Synthesizing CDK template..."
cd infrastructure
if command -v cdk > /dev/null 2>&1; then
    cdk synth --app="./mvnw -e -q compile exec:java -Dexec.mainClass=com.pm.stack.InfrastructureApp"
else
    mvn -e -q compile exec:java -Dexec.mainClass=com.pm.stack.InfrastructureApp
fi

# Get infrastructure IPs before deployment (stable, won't change)
KAFKA_IP=$(docker inspect patient-management-kafka-1 \
    --format '{{range $k,$v := .NetworkSettings.Networks}}{{if eq $k "patient-management_default"}}{{$v.IPAddress}}{{end}}{{end}}' 2>/dev/null || true)
POSTGRES_IP=$(docker inspect patient-management-postgres-1 \
    --format '{{range $k,$v := .NetworkSettings.Networks}}{{if eq $k "patient-management_default"}}{{$v.IPAddress}}{{end}}{{end}}' 2>/dev/null || true)
REDIS_IP=$(docker inspect patient-management-redis-1 \
    --format '{{range $k,$v := .NetworkSettings.Networks}}{{if eq $k "patient-management_default"}}{{$v.IPAddress}}{{end}}{{end}}' 2>/dev/null || true)

# ── Background watcher ──────────────────────────────────────────────────────
# Launched BEFORE deployment so it immediately catches ECS containers as they
# spawn and injects /etc/hosts for kafka/postgres/redis before Spring Boot
# context initialization tries to connect to them.
# Also attaches network aliases for inter-service DNS resolution.
WATCHER_PID_FILE=$(mktemp /tmp/pm-watcher.XXXXXX)
(
    SEEN=""
    ALL_SVCS="api-gateway auth-service patient-service billing-service appointment-service analytics-service"
    for attempt in $(seq 1 180); do
        for svc in $ALL_SVCS; do
            echo "$SEEN" | grep -qw "pm-$svc" && continue
            CID=$(docker ps -q --filter ancestor=pm-$svc 2>/dev/null | head -n 1)
            [ -z "$CID" ] && continue

            # Inject infra hosts immediately so Spring Boot can resolve them
            [ -n "$KAFKA_IP" ] && docker exec "$CID" bash -c \
                "grep -q '$KAFKA_IP kafka' /etc/hosts 2>/dev/null || echo '$KAFKA_IP kafka' >> /etc/hosts" 2>/dev/null || true
            [ -n "$POSTGRES_IP" ] && docker exec "$CID" bash -c \
                "grep -q '$POSTGRES_IP postgres' /etc/hosts 2>/dev/null || echo '$POSTGRES_IP postgres' >> /etc/hosts" 2>/dev/null || true
            [ -n "$REDIS_IP" ] && docker exec "$CID" bash -c \
                "grep -q '$REDIS_IP redis' /etc/hosts 2>/dev/null || echo '$REDIS_IP redis' >> /etc/hosts" 2>/dev/null || true

            # Attach network aliases (gateway handled separately)
            if [ "$svc" != "api-gateway" ]; then
                docker network disconnect patient-management_default "$CID" 2>/dev/null || true
                docker network connect \
                    --alias "$svc.patient-management.local" \
                    --alias "$svc" \
                    patient-management_default "$CID" 2>/dev/null || true
            fi
            SEEN="$SEEN pm-$svc"
        done
        sleep 2
    done
) &
WATCHER_PID=$!
echo "$WATCHER_PID" > "$WATCHER_PID_FILE"
# ─────────────────────────────────────────────────────────────────────────────

echo "4. Deploying to LocalStack..."
./localstack-deploy.sh

echo "5. Fetching Load Balancer API Gateway URL..."
ALB_DNS=$(AWS_DEFAULT_REGION=us-east-1 AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test \
    aws --endpoint-url=http://localhost:4566 elbv2 describe-load-balancers \
    --query "LoadBalancers[0].DNSName" --output text)

cd ..

if [ -z "$ALB_DNS" ] || [ "$ALB_DNS" == "None" ]; then
    echo "Warning: Could not fetch ALB DNS. Check LocalStack logs."
else
    echo "Gateway URL found: http://$ALB_DNS:4566"
    echo "6. Configuring ELB target and inter-service DNS..."
    echo "   Infrastructure IPs — kafka:$KAFKA_IP postgres:$POSTGRES_IP redis:$REDIS_IP"

    # Wait for the API gateway container to appear
    echo -n "   Waiting for api-gateway container..."
    for i in $(seq 1 30); do
        GATEWAY_CONTAINER=$(docker ps -q --filter ancestor=pm-api-gateway | head -n 1)
        [ -n "$GATEWAY_CONTAINER" ] && break
        echo -n "."
        sleep 2
    done
    echo " Found: $GATEWAY_CONTAINER"

    if [ -n "$GATEWAY_CONTAINER" ]; then
        # Inject inter-service hosts into the gateway for native DNS resolution
        for svc in auth-service patient-service billing-service appointment-service analytics-service; do
            SVC_CID=$(docker ps -q --filter ancestor=pm-$svc | head -n 1)
            if [ -n "$SVC_CID" ]; then
                SVC_IP=$(docker inspect "$SVC_CID" \
                    --format '{{range $k,$v := .NetworkSettings.Networks}}{{if eq $k "patient-management_default"}}{{$v.IPAddress}}{{end}}{{end}}' 2>/dev/null || true)
                [ -n "$SVC_IP" ] && docker exec "$GATEWAY_CONTAINER" bash -c \
                    "grep -q '$SVC_IP $svc.patient-management.local' /etc/hosts 2>/dev/null \
                     || echo '$SVC_IP $svc.patient-management.local' >> /etc/hosts" 2>/dev/null || true
            fi
        done

        # Fix ELB target: use gateway's internal Docker network IP so LocalStack LB can reach it
        GW_CONTAINER_IP=$(docker inspect "$GATEWAY_CONTAINER" \
            --format '{{range $k,$v := .NetworkSettings.Networks}}{{if eq $k "patient-management_default"}}{{$v.IPAddress}}{{end}}{{end}}' 2>/dev/null || true)
        TG_ARN=$(AWS_DEFAULT_REGION=us-east-1 AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test \
            aws --endpoint-url=http://localhost:4566 elbv2 describe-target-groups \
            --query 'TargetGroups[0].TargetGroupArn' --output text 2>/dev/null || true)

        if [ -n "$GW_CONTAINER_IP" ] && [ -n "$TG_ARN" ] && [ "$TG_ARN" != "None" ]; then
            OLD_TARGETS=$(AWS_DEFAULT_REGION=us-east-1 AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test \
                aws --endpoint-url=http://localhost:4566 elbv2 describe-target-health \
                --target-group-arn "$TG_ARN" \
                --query 'TargetHealthDescriptions[*].{Id:Target.Id,Port:Target.Port}' \
                --output text 2>/dev/null || true)
            while IFS=$'\t' read -r tid tport; do
                [ -z "$tid" ] && continue
                AWS_DEFAULT_REGION=us-east-1 AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test \
                    aws --endpoint-url=http://localhost:4566 elbv2 deregister-targets \
                    --target-group-arn "$TG_ARN" \
                    --targets "Id=$tid,Port=$tport" > /dev/null 2>&1 || true
            done <<< "$OLD_TARGETS"
            AWS_DEFAULT_REGION=us-east-1 AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test \
                aws --endpoint-url=http://localhost:4566 elbv2 register-targets \
                --target-group-arn "$TG_ARN" \
                --targets "Id=$GW_CONTAINER_IP,Port=4004" > /dev/null 2>&1 || true
            echo "   ELB target -> $GW_CONTAINER_IP:4004"
        fi

        # Upsert clean Route53 A records (avoids SetIdentifier SERVFAIL from LocalStack CloudMap)
        HOSTED_ZONE_ID=$(AWS_DEFAULT_REGION=us-east-1 AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test \
            aws --endpoint-url=http://localhost:4566 route53 list-hosted-zones \
            --query "HostedZones[?Name=='patient-management.local.'].Id" --output text 2>/dev/null \
            | sed 's|/hostedzone/||' || true)
        if [ -n "$HOSTED_ZONE_ID" ] && [ "$HOSTED_ZONE_ID" != "None" ]; then
            for svc in auth-service patient-service billing-service appointment-service analytics-service; do
                SVC_CID=$(docker ps -q --filter ancestor=pm-$svc | head -n 1)
                if [ -n "$SVC_CID" ]; then
                    SVC_IP=$(docker inspect "$SVC_CID" \
                        --format '{{range $k,$v := .NetworkSettings.Networks}}{{if eq $k "patient-management_default"}}{{$v.IPAddress}}{{end}}{{end}}' 2>/dev/null || true)
                    [ -n "$SVC_IP" ] && AWS_DEFAULT_REGION=us-east-1 AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test \
                        aws --endpoint-url=http://localhost:4566 route53 change-resource-record-sets \
                        --hosted-zone-id "$HOSTED_ZONE_ID" \
                        --change-batch "{\"Changes\":[{\"Action\":\"UPSERT\",\"ResourceRecordSet\":{\"Name\":\"$svc.patient-management.local.\",\"Type\":\"A\",\"TTL\":60,\"ResourceRecords\":[{\"Value\":\"$SVC_IP\"}]}}]}" \
                        > /dev/null 2>&1 || true
                fi
            done
        fi
    fi

    echo "7. Updating .http test files with new Gateway URL..."
    find api-requests -type f -name "*.http" \
        -exec sed -i "s|^@gateway = http://.*|@gateway = http://$ALB_DNS:4566|g" {} +

    echo "8. Waiting for all microservices to finish starting..."
    for svc in auth-service patient-service appointment-service analytics-service; do
        echo -n "   $svc..."
        for i in $(seq 1 40); do
            SVC_CID=$(docker ps -q --filter ancestor=pm-$svc | head -n 1)
            if [ -n "$SVC_CID" ] && docker logs "$SVC_CID" 2>&1 | grep -q "Started "; then
                echo " Ready!"
                break
            fi
            [ "$i" -eq 40 ] && echo " Timed out (check logs)"
            echo -n "."
            sleep 3
        done
    done
fi

# Stop the background watcher
kill "$WATCHER_PID" 2>/dev/null || true
rm -f "$WATCHER_PID_FILE"

echo "========================================================="
echo " Startup Complete!"
echo " Test your endpoints using api-requests/master-test.http"
echo "========================================================="
