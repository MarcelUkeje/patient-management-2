package com.pm.stack;

import software.amazon.awscdk.RemovalPolicy;
import software.amazon.awscdk.Stack;
import software.amazon.awscdk.StackProps;
import software.amazon.awscdk.services.ec2.Vpc;
import software.amazon.awscdk.services.ecs.*;
import software.amazon.awscdk.services.ecs.patterns.ApplicationLoadBalancedFargateService;
import software.amazon.awscdk.services.ecs.patterns.ApplicationLoadBalancedTaskImageOptions;
import software.amazon.awscdk.services.logs.LogGroup;
import software.amazon.awscdk.services.logs.RetentionDays;
import software.amazon.awscdk.services.servicediscovery.DnsRecordType;
import software.constructs.Construct;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class LocalStack extends Stack {
    private Vpc vpc;
    private Cluster ecsCluster;

    public LocalStack(final Construct scope, final String id, final StackProps props) {
        super(scope, id, props);

        this.vpc = createVpc();
        this.ecsCluster = createEcsCluster();

        FargateService authService = createFargateService("AuthService", "pm-auth-service", "auth-service",
                List.of(4005), Map.of("JWT_SECRET", "uZA4YMjrq1K3xtE21BmFcOxyKN2wW24wAn4svKvYFqubSLggtLz4VltJyQG2UyAwntIzDBxeaSXRtU5sEOv8QVOAZi6VdFZIQfba7YIaPHpXED1pHs5yJ1WMN3AxMA2Tvx8tcAygYMm2k0euhT0IHfur904YgdFe9ucrWzBgTjHldEVCJpYs4kYRyCJOK63ziGxJSCZDNX35BbjRHxxYtvZT33ToSizkZluoQ8FrH8XYdzvDA5pLIofm1Xh6iiGH"));

        FargateService billingService = createFargateService("BillingService", "pm-billing-service", "billing-service", List.of(4001, 9001), null);
        FargateService analyticsService = createFargateService("AnalyticsService", "pm-analytics-service", "analytics-service", List.of(4002), null);
        
        FargateService patientService = createFargateService("PatientService",
                "pm-patient-service",
                "patient-service",
                List.of(4000),
                Map.of(
                        "BILLING_SERVICE_ADDRESS", "billing-service.patient-management.local",
                        "BILLING_SERVICE_GRPC_PORT", "9001"
                ));

        FargateService appointmentService = createFargateService("AppointmentService",
                "pm-appointment-service",
                "appointment-service",
                List.of(4006), null);

        createApiGatewayService(
                "auth-service.patient-management.local:4005",
                "patient-service.patient-management.local:4000",
                "billing-service.patient-management.local:4001",
                "appointment-service.patient-management.local:4006",
                "analytics-service.patient-management.local:4002"
        );

        createFargateService("PrometheusService", "prom/prometheus:v2.55.0", "prometheus-prod", List.of(9090), null);
    }

    private Vpc createVpc() {
        return Vpc.Builder.create(this, "PatientManagementVPC")
                .vpcName("PatientManagementVPC")
                .maxAzs(2)
                .build();
    }

    private Cluster createEcsCluster() {
        return Cluster.Builder.create(this, "PatientManagementCluster")
                .vpc(vpc).defaultCloudMapNamespace(CloudMapNamespaceOptions.builder().name("patient-management.local").build()).build();
    }

    private FargateService createFargateService(String id, String imageName, String serviceName, List<Integer> ports, Map<String, String> additionalEnvVars) {
        FargateTaskDefinition taskDefinition = FargateTaskDefinition.Builder.create(this, id + "Task")
                .cpu(256).memoryLimitMiB(512).build();

        ContainerDefinitionOptions.Builder containerOptions = ContainerDefinitionOptions.builder()
                .image(ContainerImage.fromRegistry(imageName))
                .portMappings(ports.stream()
                        .map(port -> PortMapping.builder().containerPort(port).build()).toList())
                .logging(LogDriver.awsLogs(AwsLogDriverProps.builder()
                        .logGroup(LogGroup.Builder.create(this, id + "LogGroup")
                                .logGroupName("/ecs/" + serviceName)
                                .removalPolicy(RemovalPolicy.DESTROY)
                                .retention(RetentionDays.ONE_DAY)
                                .build())
                        .streamPrefix(serviceName)
                        .build()));

        Map<String, String> envVars = new HashMap<>();
        envVars.put("SPRING_KAFKA_BOOTSTRAP_SERVERS", "kafka:29092");
        envVars.put("SPRING_CACHE_TYPE", "redis");
        envVars.put("SPRING_DATA_REDIS_HOST", "redis");
        envVars.put("SPRING_DATA_REDIS_PORT", "6379");

        if(additionalEnvVars != null) {
            envVars.putAll(additionalEnvVars);
        }

        if(serviceName.equals("auth-service") || serviceName.equals("patient-service") || serviceName.equals("appointment-service")) {
            envVars.put("SPRING_DATASOURCE_URL", "jdbc:postgresql://postgres:5432/patientdb");
            envVars.put("SPRING_DATASOURCE_USERNAME", "postgres");
            envVars.put("SPRING_DATASOURCE_PASSWORD", "postgres");
            envVars.put("SPRING_JPA_HIBERNATE_DDL_AUTO", "update");
            envVars.put("SPRING_SQL_INIT_MODE", "always");
            envVars.put("SPRING_DATASOURCE_HIKARI_INITIALIZATION_FAIL_TIMEOUT", "60000");
        }

        containerOptions.environment(envVars);
        taskDefinition.addContainer(serviceName, containerOptions.build());

        return FargateService.Builder.create(this, id)
                .cluster(ecsCluster)
                .taskDefinition(taskDefinition)
                .assignPublicIp(false)
                .cloudMapOptions(CloudMapOptions.builder()
                        .name(serviceName)
                        .dnsRecordType(DnsRecordType.A)
                        .build())
                .serviceName(serviceName)
                .build();
    }

    private ApplicationLoadBalancedFargateService createApiGatewayService(String authDns, String patientDns, String billingDns, String appointmentDns, String analyticsDns) {
        Map<String, String> envVars = new HashMap<>();
        envVars.put("SPRING_PROFILES_ACTIVE", "prod");
        envVars.put("AUTH_SERVICE_URL", "http://" + authDns);
        envVars.put("PATIENT_SERVICE_URL", "http://" + patientDns);
        envVars.put("BILLING_SERVICE_URL", "http://" + billingDns);
        envVars.put("APPOINTMENT_SERVICE_URL", "http://" + appointmentDns);
        envVars.put("ANALYTICS_SERVICE_URL", "http://" + analyticsDns);
        envVars.put("REDIS_HOST", "redis");
        envVars.put("REDIS_PORT", "6379");
        envVars.put("SPRING_KAFKA_BOOTSTRAP_SERVERS", "kafka:29092");

        return ApplicationLoadBalancedFargateService.Builder.create(this, "APIGatewayService")
                .cluster(ecsCluster)
                .taskImageOptions(ApplicationLoadBalancedTaskImageOptions.builder()
                        .image(ContainerImage.fromRegistry("pm-api-gateway"))
                        .containerName("api-gateway")
                        .containerPort(4004)
                        .environment(envVars)
                        .logDriver(LogDriver.awsLogs(AwsLogDriverProps.builder()
                                .logGroup(LogGroup.Builder.create(this, "ApiGatewayLogGroup")
                                        .logGroupName("/ecs/api-gateway")
                                        .removalPolicy(RemovalPolicy.DESTROY)
                                        .retention(RetentionDays.ONE_DAY)
                                        .build())
                                .streamPrefix("api-gateway")
                                .build()))
                        .build())
                .cpu(256)
                .memoryLimitMiB(512)
                .assignPublicIp(false)
                .serviceName("api-gateway")
                .build();
    }
}
