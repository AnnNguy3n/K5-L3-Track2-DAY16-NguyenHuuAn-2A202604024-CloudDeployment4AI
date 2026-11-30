# Hướng dẫn thực hành Day 16

> [!IMPORTANT]
> **Dọn tài nguyên ngay sau khi lưu bằng chứng, kể cả khi deploy lỗi hoặc dừng giữa chừng.** Dùng lệnh đúng nhánh trong bảng CP0, từ cùng thư mục clone và với cùng `LAB_NAME`, Region, account hoặc project. Giữ `.states/` cho đến khi thấy `cleanup_ok lab=...`.

Đi theo CP0–CP4 và giữ bằng chứng của cùng một lượt chạy. Dùng [checklist](CHECKLIST.md) để biết khi nào có thể chuyển bước.

## CP0 · Chuẩn bị một lượt chạy

1. Hoàn tất [SETUP.md](SETUP.md), bao gồm key của provider đã chọn và phiên đăng nhập sandbox.
2. Chọn nhánh và export biến cấu hình trong [hướng dẫn AWS](aws/README.md) hoặc [hướng dẫn Google Cloud](gcp/README.md). Chọn một tên riêng từ mã được lớp cấp. Giữ nguyên tên, account/project, Region và thư mục clone trong suốt lượt chạy.
3. Chọn lệnh từ bảng. Đọc thêm [Terraform AWS](aws/terraform/README.md) hoặc [Terraform Google Cloud](gcp/terraform/README.md) nếu dùng Terraform.

| Cách chạy | Script | Lệnh deploy | Lệnh dọn |
| --- | --- | --- | --- |
| AWS CLI | `./aws/lab.sh` | `deploy v1` | `destroy` |
| AWS Terraform | `./aws/lab.sh` | `deploy-tf v1` | `destroy-tf` |
| Google Cloud CLI | `./gcp/lab.sh` | `deploy v1` | `destroy` |
| Google Cloud Terraform | `./gcp/lab.sh` | `deploy-tf v1` | `destroy-tf` |

### Chạy local nếu muốn thử key trước

```bash
docker buildx build --load -t day16-chatbot:local app
(
  read -r LLM_PROVIDER LLM_MODEL < <(python3 app/read_key.py .env --settings)
  export LLM_PROVIDER LLM_MODEL
  LLM_API_KEY="$(python3 app/read_key.py .env)" docker run --rm \
    -p 127.0.0.1:8080:8080 --env LLM_PROVIDER --env LLM_MODEL --env LLM_API_KEY day16-chatbot:local
)
```

Trong terminal khác, chạy `DAY16_SERVICE_URL=http://127.0.0.1:8080 python3 app/smoke.py`. Dừng container local trước khi dùng Cloud Run Proxy ở cổng 8080.

## CP1 · Deploy image lên cloud

Chạy lệnh deploy ở bảng CP0. Script build và push image, cấu hình key runtime và đợi dịch vụ triển khai. Giữ dòng `Deployed` gồm release và image digest. GCP CLI có thể xem digest bằng lệnh dưới nếu đầu ra deploy chỉ hiện URL.

```bash
IMAGE="${GCP_REGION:-us-central1}-docker.pkg.dev/$GCP_PROJECT/$LAB_NAME/chatbot:v1"
gcloud artifacts docker images describe "$IMAGE" --project "$GCP_PROJECT" \
  --format='value(image_summary.digest)'
```

## CP2 · Gọi API cloud

Chạy `verify` bằng script của nhánh. Ví dụ AWS.

```bash
./aws/lab.sh verify
```

`verify` gọi health check, `/version` và `/chat`. Health path là `/healthz` trên AWS và `/ready` trên Cloud Run. Giữ dòng `DAY16_SMOKE` có `status`, `version`, `provider`, `model`, `reply` và `request_id`.

## CP3 · Đối chiếu log và quyền

Chạy `logs` bằng script của nhánh rồi tìm `chat_ok` với đúng `request_id` và release vừa ghi. Giữ dòng đó để tra `latency_ms` và `tool_calls`.

Mô tả ngắn trong báo cáo danh tính triển khai, danh tính runtime, nơi key được lưu và đường request đi từ máy gọi đến container. Xem [AWS IAM và mạng](aws/README.md#2-đọc-iam-và-đường-mạng) hoặc [hướng dẫn Google Cloud](gcp/README.md).

## CP4 · Dọn tài nguyên

Giữ kết quả và log trước khi chạy đúng lệnh dọn trong bảng CP0. Lưu dòng `cleanup_ok lab=...` làm bằng chứng. Nếu chưa thấy dòng này, kiểm tra lỗi và tài nguyên còn lại trong Console trước khi nộp bài.

```bash
./aws/lab.sh destroy-tf
```

Ví dụ trên dành cho AWS Terraform. Script in `cleanup_ok` sau khi dọn thành công. Giữ thư mục `.states/` trong checkout đến khi đã xác minh cleanup. Nếu báo thiếu state, sai chủ sở hữu hoặc thiếu quyền thì kiểm tra lại checkout, danh tính và các biến cloud trước khi thử lại. AWS Secrets Manager secret tạo thủ công có bước xóa riêng trong [hướng dẫn AWS](aws/README.md#5-dọn-tài-nguyên).

## L4 · Thử phát hành và quay lui (tự chọn)

Trước CP4, deploy thêm `v2`, gọi `verify`, rồi deploy lại `v1` và kiểm tra trường `version`. Sau khi thu đủ bằng chứng, dọn theo cùng phương thức deploy.

## Khi chạy lỗi

| Tín hiệu | Kiểm tra |
| --- | --- |
| Lỗi đăng nhập hoặc thiếu quyền | Account/project đang active, Region và quyền sandbox theo [SETUP.md](SETUP.md) |
| Build hoặc push thất bại | Docker đang chạy, tên lab và registry đúng, tag mới khi build nội dung khác |
| `verify` trả 502 | Key khớp provider, model có quyền truy cập và hỗ trợ tool calling. Đọc log của lượt gọi |
| Gọi Cloud Run bị từ chối | Phiên gcloud active có quyền Cloud Run Invoker và đang dùng `/ready` cho health |
| Gọi ECS bị timeout | Task đang healthy và IPv4 hiện tại nằm trong rule `STUDENT_CIDR` |
