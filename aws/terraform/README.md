# Terraform AWS · ECS trên Fargate

> [!IMPORTANT]
> **Sau khi lưu bằng chứng, chạy `./aws/lab.sh destroy-tf` từ gốc repo**, kể cả nếu deploy lỗi hoặc dừng sớm. Script gọi `terraform destroy` với state của lab. Giữ cùng checkout, `.states/`, AWS account, Region và `LAB_NAME` cho đến khi thấy `cleanup_ok lab=...`. Nếu tự tạo AWS Secrets Manager secret riêng cho lab, [thu hồi secret đó](../README.md#5-dọn-tài-nguyên).

Chuẩn bị Docker, Terraform, jq và `LLM_API_KEY` theo hướng dẫn setup. [SETUP.md](../../SETUP.md)

## Chạy trọn lab

Đăng nhập bằng AWS CLI, xác minh đúng account và đặt `LAB_NAME`, `AWS_REGION` theo guide. Nếu dùng profile, export `AWS_PROFILE` để Terraform và AWS CLI cùng dùng phiên sandbox. Sau đó chạy từ gốc repo, trong cùng terminal. [Kết nối Terraform với AWS](../../GUIDE.md#aws-identity-center)

```bash
./aws/lab.sh deploy-tf v1
./aws/lab.sh verify
./aws/lab.sh logs
```

Lưu kết quả kiểm tra và log, rồi thu hồi tài nguyên.

```bash
./aws/lab.sh destroy-tf
```

`deploy-tf` tự khởi tạo Terraform, tạo hạ tầng nền, build và push image lên ECR, cấu hình key rồi tạo ECS service bằng digest của image. Script lấy IPv4 công cộng của máy chạy lệnh. Có thể đặt `STUDENT_CIDR` thành IPv4 `/32` của máy gọi API nếu hai máy khác nhau.

`verify` gọi `/healthz`, `/version` và `/chat`. Dùng `request_id` trong kết quả để tìm dòng `chat_ok` từ `logs`. Thu thập bằng chứng trước khi chạy `destroy-tf`.

## Xem Terraform và cấu hình nâng cao

- [Cấu hình hạ tầng](main.tf) tạo IAM execution role, VPC, hai subnet, security group, ECR, ECS Fargate và CloudWatch.
- Script tạo SSM Parameter Store `SecureString` riêng cho từng provider. Khi cần thay key đã lưu của cùng provider, dùng secret ARN mới hoặc dọn lab cũ rồi deploy lại sau khi cập nhật `.env`. Nếu lớp đã cấp AWS Secrets Manager secret, export `AWS_LLM_SECRET_ARN` trước khi deploy. State giữ ARN tham chiếu. `destroy-tf` thu hồi SSM parameter do lab quản lý.
- Dùng `./aws/lab.sh deploy-tf v2` cho bản mới, rồi `./aws/lab.sh deploy-tf v1` để trở về digest v1. ECR dùng tag bất biến.
- Giữ state trong thư mục `aws/terraform/.states/` đến khi dọn tài nguyên xong. Dùng tên lab khác nếu chọn thêm luồng CloudFormation.

Tham khảo [Terraform ECS service](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service).
