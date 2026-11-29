# Day 16 · Triển khai chatbot trên cloud

**L3/L4 · Giai đoạn 2 · Track 2**

Dùng chatbot có sẵn để build image, triển khai lên cloud và theo dõi một request thật từ API đến log. AWS là ví dụ chính. Google Cloud là nhánh tự chọn. Mỗi học viên làm một nhánh cloud bằng CLI hoặc Terraform.

## Mục tiêu học tập

| Làm được | Bằng chứng |
| --- | --- |
| Đưa image lên registry và chạy chatbot trên cloud | Image digest và kết quả deploy |
| Gọi API bằng một model tự chọn | Health check, release, provider, model và câu trả lời |
| Truy vết một request và thu hồi tài nguyên | Cùng `request_id` trong response và log, kết quả dọn lab |

## Đọc theo thứ tự

1. [SETUP.md](SETUP.md) để chọn provider LLM và chuẩn bị CLI. [PDF Console và xác thực CLI](output/pdf/day16-cloud-console-cli.pdf) có hướng dẫn theo màn hình.
2. [GUIDE.md](GUIDE.md) để deploy, kiểm tra API, đối chiếu log và dọn.
3. [CHECKLIST.md](CHECKLIST.md) để tự kiểm CP0–CP4.
4. [RUBRIC.md](RUBRIC.md), [SUBMISSION.md](SUBMISSION.md) và [mẫu báo cáo](REPORT_TEMPLATE.md) để chuẩn bị bài nộp.

## Bắt đầu nhanh

Sau khi đăng nhập AWS sandbox và cấu hình `.env`, ví dụ chạy nhánh Terraform từ gốc repo như sau.

```bash
export LAB_NAME="day16-<MA_NHOM>"
export AWS_REGION=us-east-1
./aws/lab.sh deploy-tf v1
./aws/lab.sh verify
./aws/lab.sh logs
```

Thay `<MA_NHOM>` bằng mã riêng được lớp cấp trước khi chạy. Giữ bằng chứng rồi chạy `./aws/lab.sh destroy-tf` trong cùng thư mục clone. Nếu chọn nhánh khác, dùng lệnh tương ứng trong bảng.

| Cloud | Luồng CLI | Terraform tự chọn |
| --- | --- | --- |
| **AWS** | [ECR, ECS Fargate và CloudWatch](aws/README.md) | [Terraform AWS](aws/terraform/README.md) |
| **Google Cloud** | [Artifact Registry, Cloud Run và Cloud Logging](gcp/README.md) | [Terraform Google Cloud](gcp/terraform/README.md) |

## Cấu trúc repo

| Đường dẫn | Vai trò |
| --- | --- |
| `app/` | Chatbot, Dockerfile và lệnh kiểm chứng API |
| `aws/`, `gcp/` | Script triển khai, cấu hình cloud và hướng dẫn từng nhánh |
| `output/pdf/` | Hướng dẫn Console và xác thực CLI |
| `REPORT_TEMPLATE.md` | Mẫu để điền bằng chứng của lượt chạy |

Core được chấm trên một lượt chạy cloud theo [rubric 100 điểm](RUBRIC.md). L4 có thể thử phát hành và quay lui sau khi hoàn tất core.
