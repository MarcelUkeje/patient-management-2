package com.pm.stack;

import software.amazon.awscdk.App;

public class InfrastructureApp {
    public static void main(final String[] args) {
        App app = new App();
        new LocalStack(app, "localstack", null);
        app.synth();
    }
}
