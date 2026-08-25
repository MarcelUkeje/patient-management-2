#!/bin/bash
for svc in auth-service billing-service analytics-service patient-service appointment-service api-gateway; do
    (cd $svc && docker build -t pm-$svc:latest .) &
done
wait
