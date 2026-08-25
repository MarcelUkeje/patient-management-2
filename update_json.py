import json

with open("infrastructure/cdk.out/localstack.template.json", "r") as f:
    data = json.load(f)

for res_name, res in data.get("Resources", {}).items():
    if res.get("Type") == "AWS::ECS::TaskDefinition":
        for container in res.get("Properties", {}).get("ContainerDefinitions", []):
            env_vars = container.get("Environment", [])
            for env in env_vars:
                if env["Name"] == "SPRING_KAFKA_BOOTSTRAP_SERVERS":
                    env["Value"] = "kafka:9092"
                elif env["Name"] == "SPRING_DATASOURCE_URL":
                    # Hardcode the jdbc url depending on container name
                    container_name = container.get("Name", "patient-service")
                    env["Value"] = f"jdbc:postgresql://postgres:5432/{container_name}-db"
                elif env["Name"] == "SPRING_DATASOURCE_PASSWORD":
                    env["Value"] = "postgres"
                elif env["Name"] == "SPRING_DATASOURCE_USERNAME":
                    env["Value"] = "postgres"
                elif env["Name"] == "SPRING_DATA_REDIS_HOST" or env["Name"] == "REDIS_HOST":
                    env["Value"] = "redis"
                elif env["Name"] == "SPRING_DATA_REDIS_PORT" or env["Name"] == "REDIS_PORT":
                    env["Value"] = "6379"

with open("infrastructure/cdk.out/localstack.template.json", "w") as f:
    json.dump(data, f, indent=2)

