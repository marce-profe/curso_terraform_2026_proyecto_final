# MÓDULO logs · Bucket S3 para los logs, con caducidad de los objetos

resource "aws_s3_bucket" "logs" {
  bucket        = var.nombre
  force_destroy = true
}


resource "aws_s3_bucket_public_access_block" "logs" {
  bucket = aws_s3_bucket.logs

  #Corrige AWS-0086 (HIGH): No public access block so not blocking public acls
  block_public_acls       = true
  #Corrige AWS-0087 (HIGH): No public access block so not blocking public policies
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true 
}

# Excepción justificada: en un curso no necesitamos cifrado KMS
# podemos dejar el cifrado por defecto AES256 (que indicamos explícitamente)
#trivy:ignore:AWS-0132
resource "aws_s3_bucket_server_side_encryption_configuration" "logs" {
  bucket = aws_s3_bucket.logs

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "logs" {
  bucket = aws_s3_bucket.logs.id

  versioning_configuration {
    status = "Enabled"
  }
}


resource "aws_s3_bucket_lifecycle_configuration" "logs" {
  bucket = aws_s3_bucket.logs.id

  rule {
    id     = "caducar-logs"
    status = "Enabled"

    filter {}

    expiration {
      days = var.dias_retencion
    }

    noncurrent_version_expiration {
      noncurrent_days = var.dias_retencion
    }
  }
}
