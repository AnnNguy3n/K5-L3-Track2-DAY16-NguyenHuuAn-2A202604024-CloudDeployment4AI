# Terraform Google Cloud · Cloud Run

> [!IMPORTANT]
> **Sau khi lưu bằng chứng, chạy `./gcp/lab.sh destroy-tf` từ gốc repo**, kể cả nếu deploy lỗi hoặc dừng sớm. Script gọi `terraform destroy` với state của lab. Giữ cùng checkout, `.states/`, project, Region và `LAB_NAME` cho đến khi thấy `cleanup_ok lab=...`.

Nhánh tự chọn cho cùng chatbot với [hướng dẫn Google Cloud CLI](../README.md). Chuẩn bị project sandbox có billing, gcloud, Docker Buildx, Python 3, jq, Terraform 1.9+ và `LLM_API_KEY` trong `.env`. Xem [hướng dẫn đăng nhập có ảnh](../../output/pdf/day16-cloud-console-cli.pdf) nếu cần.

## Chạy trọn lab

Chạy từ thư mục gốc repo. Chọn tên riêng cho nhóm và dùng cùng tên, project, Region khi dọn tài nguyên.

```bash
gcloud auth login
export GCP_PROJECT=PROJECT_ID_DUOC_CAP
export LAB_NAME="day16-<MA_NHOM>-tf"
export GCP_REGION=us-central1

./gcp/lab.sh deploy-tf v1
./gcp/lab.sh verify
./gcp/lab.sh logs
./gcp/lab.sh destroy-tf
```

`deploy-tf` dùng phiên gcloud đang hoạt động để chạy Terraform. Script tạo Artifact Registry, service account và Secret Manager, build và push image, thêm key từ `.env` rồi triển khai Cloud Run bằng digest của image.

Project cần bật Artifact Registry, Cloud Run, IAM và Secret Manager. Nếu được phép tự bật API, chạy `TF_VAR_enable_project_services=true ./gcp/lab.sh deploy-tf v1`. Các API cấp project vẫn được bật sau khi dọn lab.

`verify` gọi trực tiếp `/ready`, `/version` và `/chat` bằng ID token của phiên gcloud. Người gọi cần quyền Cloud Run Invoker trên service. Dùng `request_id` để tìm dòng `chat_ok` trước khi dọn lab.

## Xem Terraform và cấu hình nâng cao

- [Cấu hình hạ tầng](main.tf) mô tả image, startup probe, runtime service account và IAM trên secret. State lưu thông tin tham chiếu tới secret version. Giá trị key được ghi vào Secret Manager qua gcloud.
- Nếu cần cấp quyền cho một caller cụ thể, đặt `TF_VAR_invoker_member=user:EMAIL_HOC_VIEN` trước khi deploy. Mỗi lượt deploy đọc key hiện tại để thêm secret version. Khi muốn dùng lại một version, đặt `GCP_SECRET_VERSION`.
- Dùng `./gcp/lab.sh deploy-tf v2` cho bản mới, rồi `./gcp/lab.sh deploy-tf v1` để trở về digest v1. Artifact Registry dùng tag bất biến.
- Giữ state trong thư mục `gcp/terraform/.states/` đến khi dọn tài nguyên xong. Dùng tên lab khác nếu chọn thêm luồng gcloud.

Tham khảo [Terraform Cloud Run service](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/cloud_run_v2_service) và [xác thực request Cloud Run](https://docs.cloud.google.com/run/docs/authenticating/developers).
