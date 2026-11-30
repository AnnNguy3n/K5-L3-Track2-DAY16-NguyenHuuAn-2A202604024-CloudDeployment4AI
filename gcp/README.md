# Hướng dẫn Google Cloud · Cloud Run

> [!IMPORTANT]
> **Sau khi lưu bằng chứng, chạy `./gcp/lab.sh destroy` từ gốc repo**, kể cả nếu deploy lỗi hoặc dừng sớm. Giữ cùng checkout, project, Region và `LAB_NAME`, rồi kiểm tra dòng `cleanup_ok lab=...`.

[Hướng dẫn Console và xác thực CLI](../output/pdf/day16-cloud-console-cli.pdf) · [Nhánh Terraform tự chọn](terraform/README.md)

Nhánh tự chọn dùng cùng Docker image và API với AWS. Artifact Registry giữ image, Cloud Run chạy container và Cloud Logging nhận log. Cloud Run xác thực caller bằng IAM. Service account của ứng dụng là một danh tính riêng.

## 1. Đăng nhập và chọn sandbox

Từ thư mục gốc của repo, chạy:

```bash
gcloud auth login
export GCP_PROJECT=PROJECT_ID_DUOC_CAP
export GCP_REGION=us-central1
export LAB_NAME="day16-<MA_NHOM>"
gcloud projects describe "$GCP_PROJECT" --format='value(projectId)'
```

Dùng project có billing được bật. Người triển khai cần quyền tạo service account, Artifact Registry repository và Cloud Run service, quyền sử dụng service account đó và quyền quản lý secret của lab nếu chọn Secret Manager. Nếu quản trị viên đã bật Artifact Registry, Cloud Run, IAM và Secret Manager theo nhánh cần dùng, đặt `GCP_ENABLE_APIS=0` để script bỏ qua bước bật API.

## 2. Build, push và triển khai

Điền `LLM_API_KEY` trong `.env` hoặc export biến đó. Script tạo repo riêng, push image Linux amd64, triển khai Cloud Run bằng digest, rồi gắn một service account riêng. Mặc định script tạo một Secret Manager secret và cấp `roles/secretmanager.secretAccessor` trên đúng secret cho service account. Script thêm một secret version khi deploy để gắn đúng key với release. Để dùng version đã có, đặt `GCP_SECRET_VERSION` trước khi triển khai.

```bash
./gcp/lab.sh deploy v1
./gcp/lab.sh verify
./gcp/lab.sh logs
```

`verify` gọi trực tiếp `/ready`, `/version` và `/chat` bằng ID token. Caller cần quyền `run.routes.invoke` để gọi service. Quản trị viên có thể cấp `roles/run.invoker` trên đúng service cho học viên.

Nếu muốn gọi từng API thủ công, mở `./gcp/lab.sh proxy`, giữ terminal đó mở rồi chạy các lệnh sau ở terminal khác.

```bash
BASE_URL=http://127.0.0.1:8080
curl -fsS "$BASE_URL/ready"
curl -fsS "$BASE_URL/version"
curl -fsS "$BASE_URL/chat" -H 'Content-Type: application/json' \
  --data '{"message":"Theo Day 16, Artifact Registry và Cloud Run phối hợp thế nào?"}'
```

Có thể gọi HTTPS trực tiếp bằng ID token từ phiên gcloud nếu máy chưa có Cloud Run Proxy.

```bash
BASE_URL="$(./gcp/lab.sh endpoint)"
{ printf 'Authorization: Bearer '; gcloud auth print-identity-token; } |
  curl -fsS -H @- "$BASE_URL/ready"
```

Dùng đường dẫn `/ready` để kiểm tra Cloud Run. Nếu endpoint trả lỗi, đối chiếu URL, danh tính caller và request logs của revision. [Chẩn đoán HTTP 404](https://docs.cloud.google.com/run/docs/troubleshooting#http_404_not_found)

Chạy `./gcp/lab.sh logs` ở terminal có các biến cấu hình để đối chiếu `request_id` và số tool calls. Để thử release mới, ghi lại revision hiện tại trước khi triển khai `v2`. Có thể đưa traffic về revision cũ bằng `gcloud run services update-traffic "$LAB_NAME" --project "$GCP_PROJECT" --region "$GCP_REGION" --to-revisions "REVISION_CU=100"`.

## 3. Tuỳ chọn cấu hình key trực tiếp

Trong sandbox riêng với key lab dùng ngắn hạn, `GCP_KEY_STORE=env ./gcp/lab.sh deploy v1` đọc key từ `.env` và đưa vào biến môi trường của Cloud Run revision. Người có quyền đọc cấu hình revision có thể đọc giá trị biến này. Dùng Secret Manager khi làm trên project dùng chung.

## 4. Dọn tài nguyên

Dừng lệnh proxy rồi chạy:

```bash
./gcp/lab.sh destroy
```

Script xóa Cloud Run service, secret của lab nếu có, service account và Artifact Registry repo của nhóm. Các project API đã bật vẫn có thể phục vụ lab khác. Cloud Run có thể scale về 0. Artifact Registry, Secret Manager, Cloud Logging và provider LLM được tính phí theo cấu hình và mức sử dụng.

Tài liệu [Cloud Run deploy](https://docs.cloud.google.com/run/docs/deploying) · [Service identity](https://docs.cloud.google.com/run/docs/configuring/services/service-identity) · [Cloud Run và Secret Manager](https://docs.cloud.google.com/run/docs/configuring/services/secrets)
