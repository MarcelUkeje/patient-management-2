#!/bin/bash

set -e # Stops the script if any commands fails

cd "$(dirname "$0")"

export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1

aws --endpoint-url=http://localhost:4566 s3 mb s3://cfn-templates || true
python3 -c '
import json
with open("cdk.out/localstack.template.json") as f: d = json.load(f)
if "Parameters" in d: del d["Parameters"]
with open("cdk.out/localstack.template.json", "w") as f: json.dump(d, f)
'
aws --endpoint-url=http://localhost:4566 s3 cp "cdk.out/localstack.template.json" s3://cfn-templates/localstack.template.json

aws --endpoint-url=http://localhost:4566 cloudformation delete-stack --stack-name pm-stack || true
aws --endpoint-url=http://localhost:4566 cloudformation wait stack-delete-complete --stack-name pm-stack || true

aws --endpoint-url=http://localhost:4566 cloudformation create-stack \
    --stack-name pm-stack \
    --template-url http://s3.localhost.localstack.cloud:4566/cfn-templates/localstack.template.json || true
aws --endpoint-url=http://localhost:4566 cloudformation wait stack-create-complete --stack-name pm-stack || true





aws --endpoint-url=http://localhost:4566 elbv2 describe-load-balancers \
    --query "LoadBalancers[0].DNSName" --output text
