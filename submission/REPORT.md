# Báo cáo Day 16 · Triển khai chatbot trên cloud

## Lượt chạy

| Trường | Giá trị |
| --- | --- |
| Họ tên và MSSV | Nguyen Huu An · `2A202604024` |
| Cloud và cách triển khai | AWS · AWS CLI (CloudFormation) |
| Tên lab và Region | `day16-2a202604024` · `us-east-1` |
| Release, provider và model | `v1` · `openai` · `gpt-5.4-mini` |
| Image digest | `sha256:a8c7653b5ecd843a83663507893584159b24a84f9fad225080b653efc790d19c` |

## Deploy và kiểm chứng API

### CP1 · Triển khai

Triển khai bằng lệnh `./aws/lab.sh deploy v1`. Kết quả kiểm tra trực tiếp qua AWS CLI:

| Tài nguyên | Kết quả |
| --- | --- |
| CloudFormation | Stack `day16-2a202604024` ở trạng thái `UPDATE_COMPLETE`. |
| ECS Fargate | Service `chatbot` ở trạng thái `ACTIVE`, rollout `COMPLETED`, có 1/1 task `RUNNING` và `HEALTHY`. |
| ECR | Digest của tag `v1` khớp với digest trong task definition mà service đang chạy. |
| AWS Secrets Manager | Secret `day16/day16-2a202604024/llm-api-key/openai` đã được tạo. Task definition tham chiếu secret này để cấp `LLM_API_KEY` cho container. |

### CP2 · Kiểm chứng API

Lệnh `./aws/lab.sh verify` kiểm tra `/healthz`, `/version` và `/chat` trên ECS Fargate. Kết quả từ lượt chạy cloud được ghi bên dưới.

```text
DAY16_SMOKE {"status": "ok", "version": "v1", "model": "gpt-5.4-mini", "provider": "openai", "request_id": "4ea94eacde754676a62adfdebb204dfb", "reply": "Theo ghi chú Day 16, triển khai chatbot trên cloud thường gồm các bước chính sau:\n\n**AWS**\n1. Đóng gói chatbot thành **container image**\n2. Đẩy image lên **ECR**  \n3. Dùng **ECS** để chạy service\n4. **Fargate** cung cấp tài nguyên compute\n5. Log được gửi về **CloudWatch**\n\n**Google Cloud**\n1. Đóng gói chatbot thành **container image**\n2. Đẩy image lên **Artifact Registry**\n3. Triển khai lên **Cloud Run**\n4. Log được gửi về **Cloud Logging**\n\nNếu bạn muốn, mình có thể tóm tắt thành một sơ đồ luồng ngắn gọn hơn."}
```

## Đối chiếu log

CloudWatch Logs ghi nhận request trong nhóm `/ecs/day16-2a202604024` tại `us-east-1`.

```text
INFO:     chat_ok request_id=4ea94eacde754676a62adfdebb204dfb version=v1 latency_ms=4498 tool_calls=2
```

`request_id` khớp với dòng `DAY16_SMOKE` ở CP2. Request chạy trên release `v1` và thực hiện 2 lần gọi tool. Thời gian xử lý ghi trong log là `4498 ms`.

## Danh tính, đường request và secret

- **Danh tính deploy.** Mình dùng IAM user qua AWS CLI profile `day16` để đẩy image lên ECR và triển khai stack bằng CloudFormation.
- **Danh tính runtime và secret.** Khi khởi động task, ECS Fargate dùng task execution role để kéo image từ ECR, gửi log sang CloudWatch và đọc đúng secret `day16/day16-2a202604024/llm-api-key/openai` mà mình đã tạo trong AWS Secrets Manager. ECS cấp giá trị secret cho container qua biến môi trường `LLM_API_KEY`. Task definition chỉ khai báo `ExecutionRoleArn`. Chatbot dùng key này để gọi OpenAI qua HTTPS.
- **Đường request.** Lệnh `verify` gửi `POST /chat` qua HTTP tới IPv4 công cộng của task Fargate trên cổng `8080`. Security group chỉ cho phép địa chỉ IPv4 `/32` đã cấu hình cho máy gọi. FastAPI xử lý request trong container, gọi OpenAI và trả phản hồi có `request_id`. Dòng `chat_ok` mang cùng ID được chuyển tới CloudWatch qua driver `awslogs`.

## Dọn tài nguyên

Dọn lab `day16-2a202604024` tại `us-east-1` bằng `./aws/lab.sh destroy`. Script xác nhận hoàn tất sau khi thu hồi stack CloudFormation.

```text
cleanup_ok lab=day16-2a202604024
```

Sau khi dọn stack, mình chạy `aws secretsmanager delete-secret` để lên lịch xóa secret OpenAI của lab. AWS trả về thời điểm xóa dự kiến.

```json
{
  "Name": "day16/day16-2a202604024/llm-api-key/openai",
  "DeletionDate": "2027-01-01T08:20:14.534000+07:00"
}
```
