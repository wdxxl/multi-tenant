## terraform init, plan & apply in local
```bash
export AWS_PROFILE="wdxxl-virgina"
export AWS_DEFAULT_PROFILE="wdxxl-virgina"
export REGION="us-east-1"
```

```bash
terraform init
terraform plan
```

## TF Version
```bash
% terraform --version
Terraform v1.14.9
on darwin_arm64
```

## Ops
### 01 aws configure
### 01. manually create S3 bucket for env.tf store the tfstate
```bash
aws --profile wdxxl-virgina s3api create-bucket --bucket wdxxl-tf-virginia-infra --region us-east-1
```
