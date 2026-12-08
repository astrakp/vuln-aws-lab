# --- Sensitive bucket (should be private; IAM over-exposes it) ---
resource "aws_s3_bucket" "sensitive" {
  bucket        = "vulnlab-sensitive-data"
  force_destroy = true
}

resource "aws_s3_object" "secret" {
  bucket  = aws_s3_bucket.sensitive.id
  key     = "secret.txt"
  content = "LAB-ONLY: demo secret record. In a real breach this would be customer data."
}

# --- Publicly misconfigured bucket (intentional) ---
resource "aws_s3_bucket" "public_assets" {
  bucket        = "vulnlab-public-assets"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "public_assets" {
  bucket                  = aws_s3_bucket.public_assets.id
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_acl" "public_assets" {
  bucket = aws_s3_bucket.public_assets.id
  acl    = "public-read"
  depends_on = [aws_s3_bucket_public_access_block.public_assets]
}

resource "aws_s3_object" "public_file" {
  bucket  = aws_s3_bucket.public_assets.id
  key     = "readme.txt"
  content = "Public asset (intentionally world-readable in this lab)."
}

# --- Over-permissive workload role (intentional) ---
data "aws_iam_policy_document" "assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "workload" {
  name               = "demo-role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

data "aws_iam_policy_document" "overpermissive" {
  # VULN: wildcard actions/resources far beyond least privilege
  statement {
    sid     = "OverPermissiveS3"
    actions = ["s3:*"]
    resources = ["*"]
  }
  statement {
    sid     = "ReadIAM"
    actions = ["iam:Get*", "iam:List*"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "workload_policy" {
  name   = "demo-overpermissive"
  role   = aws_iam_role.workload.id
  policy = data.aws_iam_policy_document.overpermissive.json
}

output "sensitive_bucket" { value = aws_s3_bucket.sensitive.bucket }
output "public_bucket"    { value = aws_s3_bucket.public_assets.bucket }
output "role_name"        { value = aws_iam_role.workload.name }
