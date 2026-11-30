# Hướng dẫn AWS · ECS trên Fargate

> [!IMPORTANT]
> **Sau khi lưu bằng chứng, chạy `./aws/lab.sh destroy` từ gốc repo**, kể cả nếu deploy lỗi hoặc dừng sớm. Giữ cùng checkout, AWS account, Region và `LAB_NAME`, rồi kiểm tra dòng `cleanup_ok lab=...`. Xem [bước dọn tài nguyên](#5-dọn-tài-nguyên) nếu đã tự tạo Secrets Manager secret cho lab.

[Hướng dẫn Console và xác thực CLI](../output/pdf/day16-cloud-console-cli.pdf) · [Nhánh Terraform tự chọn](terraform/README.md)

Docker image đi vào ECR. ECS chạy một task Fargate trong VPC của lab. Task gửi log sang CloudWatch và gọi provider LLM bằng HTTPS. AWS CloudFormation định nghĩa hạ tầng, còn `aws/lab.sh` điều khiển triển khai bằng AWS CLI.

## 1. Kiểm tra danh tính và phạm vi lab

Dùng phiên đăng nhập AWS được lớp cấp. Nếu lớp dùng IAM Identity Center, cấu hình profile bằng `aws configure sso` và đăng nhập bằng `aws sso login --profile TEN_PROFILE` trước khi chạy. Chọn AWS account sandbox, Region và tên lab riêng của nhóm.

```bash
export AWS_PROFILE=day16-sandbox  # Bỏ dòng này nếu dùng credential mặc định.
export AWS_REGION=us-east-1
aws sts get-caller-identity

export LAB_NAME="day16-<MA_NHOM>"
export STUDENT_CIDR="$(curl -4fsS https://checkip.amazonaws.com)/32"
```

Danh tính triển khai cần quyền CloudFormation và các quyền tạo tài nguyên lab tương ứng. Nếu lớp cấp CloudFormation service role, đặt `AWS_CLOUDFORMATION_ROLE_ARN` để dùng role đó. Đọc template để xác định tài nguyên giảng viên cần cấp trước và phạm vi `iam:PassRole` cần thiết.

## 2. Đọc IAM và đường mạng

Mở [infra.yaml](infra.yaml) và xác định các phần sau.

- **IAM.** Task execution role chỉ kéo image từ ECR repo của stack, ghi vào log streams của stack và đọc đúng ARN chứa key. `ecr:GetAuthorizationToken` dùng `Resource: '*'` vì action đó không hỗ trợ resource scope. Mã chatbot chỉ gọi provider LLM nên container không cần ECS task role.
- **VPC.** Hai subnet nằm ở hai Availability Zone. Route table có đường đến Internet Gateway. ECS gắn public IPv4 cho task để kéo image và gọi provider LLM. Security group chỉ nhận TCP 8080 từ IPv4 `/32` của học viên, và cho phép HTTPS outbound.
- **ECS.** Service giữ một task Fargate. Container health check gọi `/healthz`. Task definition trỏ đến một ECR image digest và gửi stdout/stderr qua driver `awslogs`.

Endpoint HTTP của lab giới hạn theo IP và chỉ dùng dữ liệu mẫu. Khi task được thay thế, lấy URL mới bằng lệnh `endpoint`.

## 3. Build, push và triển khai

Từ thư mục gốc của repo, chạy:

```bash
./aws/lab.sh deploy v1
./aws/lab.sh verify
./aws/lab.sh logs
```

Có thể gọi từng API thủ công để quan sát request và response.

```bash
BASE_URL="$(./aws/lab.sh endpoint)"
curl -fsS "$BASE_URL/healthz"
curl -fsS "$BASE_URL/version"
curl -fsS "$BASE_URL/chat" -H 'Content-Type: application/json' \
  --data '{"message":"Theo Day 16, vai trò của Fargate là gì?"}'
```

Lần chạy đầu tạo VPC, IAM, ECR, ECS cluster và CloudWatch log group. Script sau đó push image, đọc digest từ ECR và cập nhật stack với task definition và service. ECR dùng tag bất biến. Dùng release mới khi thay đổi code. Triển khai `v2` rồi chạy lại `deploy v1` để chuyển service về image digest của bản đầu và gọi lại `/version`.

Mặc định script lấy key từ `.env` hoặc môi trường shell và ghi vào SSM Parameter Store dưới dạng `SecureString`. Ở thời điểm khởi động, ECS inject key qua trường `Secrets` của task definition.

## 4. Tuỳ chọn AWS Secrets Manager

Tạo secret riêng của nhóm một lần, hoặc dùng ARN của secret đã được cấp trong cùng account và Region. Ví dụ tạo một secret chứa đúng giá trị key:

```bash
export AWS_LLM_SECRET_ARN="$(./aws/lab.sh create-secret)"
./aws/lab.sh deploy v1
```

Nếu dùng khóa KMS do nhóm tự quản lý, cấp thêm `kms:Decrypt` trên đúng khóa cho execution role trước khi deploy. Khi giá trị secret đổi, khởi động task mới để ECS đọc phiên bản mới.

## 5. Dọn tài nguyên

```bash
./aws/lab.sh destroy
```

Lệnh chờ xóa stack, gồm ECS, ECR images, log group và VPC, rồi thu hồi Parameter Store do solution tạo. Nếu đã tự tạo AWS Secrets Manager secret cho bài lab, dùng `aws secretsmanager delete-secret --region "$AWS_REGION" --secret-id "$AWS_LLM_SECRET_ARN"` để lên lịch xóa đúng secret đó. Fargate, public IPv4, ECR, CloudWatch và provider LLM có thể phát sinh chi phí trong quá trình chạy bài.

Tài liệu [AWS CLI và Fargate](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/ECS_AWSCLI_Fargate.html) · [ECS task execution role](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task_execution_IAM_role.html) · [Inject giá trị từ Parameter Store](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/secrets-envvar-ssm-paramstore.html)
