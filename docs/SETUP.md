# 📚 Путівник по установці

Детальний путівник як налаштувати та запустити проект.

## 📋 Вимоги

### Для локального тестування:
- **Node.js:** >= 18.x ([завантажити](https://nodejs.org/))
- **Docker:** >= 20.x ([завантажити](https://docker.com/))
- **AWS CLI:** >= 2.x ([встановити](https://aws.amazon.com/cli/))
- **Terraform:** >= 1.5.x ([завантажити](https://www.terraform.io/))

### Для AWS розгортання:
- AWS акаунт з достатнім лімітом кредитів
- AWS IAM користувач з EC2, RDS, ElastiCache, AppRunner, IAM дозволами

---

## 🚀 Швидкий старт (Docker Compose)

Найпростіший спосіб — використовувати Docker Compose для локального тестування:

```bash
# Клонуйте репо
git clone <repo_url>
cd terraform-aws-app

# Запустіть сервіси
docker-compose up

# У іншому терміналі перевірте здоров'я:
curl http://localhost:3000/health
```

**Зупинення:**
```bash
docker-compose down
```

---

## 🛠️ Крок за кроком: Локальне тестування

### 1. Установка залежностей

```bash
cd app
npm install
```

### 2. Запуск PostgreSQL та Redis локально

```bash
# PostgreSQL (фонові процеси)
docker run -d --name postgres \
  -e POSTGRES_PASSWORD=password \
  -e POSTGRES_DB=appdb \
  -p 5432:5432 \
  postgres:15

# Redis
docker run -d --name redis \
  -p 6379:6379 \
  redis:7-alpine
```

### 3. Встановлення змінних середовища

**Linux/macOS:**
```bash
export DATABASE_HOST=localhost
export DATABASE_PORT=5432
export DATABASE_NAME=appdb
export DATABASE_USER=postgres
export DATABASE_PASSWORD=password
export REDIS_HOST=localhost
export REDIS_PORT=6379
```

**Windows PowerShell:**
```powershell
$env:DATABASE_HOST = "localhost"
$env:DATABASE_PORT = "5432"
$env:DATABASE_NAME = "appdb"
$env:DATABASE_USER = "postgres"
$env:DATABASE_PASSWORD = "password"
$env:REDIS_HOST = "localhost"
$env:REDIS_PORT = "6379"
```

### 4. Запуск застосунку

```bash
npm run start:dev
```

Побачите:
```
🚀 Server running on http://localhost:3000
📊 Health check: http://localhost:3000/health
```

### 5. Тестування

```bash
# Health check
curl http://localhost:3000/health | jq .

# Очікуваний результат:
{
  "status": "healthy",
  "services": {
    "database": {"status": "ok", ...},
    "cache": {"status": "ok", ...}
  }
}
```

### 6. Очистка

```bash
docker stop postgres redis
docker rm postgres redis
```

---

## 🐳 Побудова та push Docker образу

### 1. Налаштування AWS ECR

```bash
# Встановіть змінні
export AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
export AWS_REGION=eu-west-3
export IMAGE_NAME=terraform-test-app

# Створіть ECR репо
aws ecr create-repository --repository-name $IMAGE_NAME --region $AWS_REGION

# Логін
aws ecr get-login-password --region $AWS_REGION | \
  docker login --username AWS --password-stdin \
  $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com
```

### 2. Побудова образу

```bash
cd app

# Побудуйте
docker build -t $IMAGE_NAME:latest .

# Тегуйте для ECR
docker tag $IMAGE_NAME:latest \
  $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$IMAGE_NAME:latest

# Push в ECR
docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$IMAGE_NAME:latest
```

### 3. Збережіть ECR URI

```bash
# Вам потрібно це значення для terraform.tfvars
echo "$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$IMAGE_NAME:latest"
```

---

## 🚀 Розгортання на AWS через Terraform

### 1. Налаштування Terraform

```bash
cd terraform

# Копіюйте шаблон
cp terraform.tfvars.example terraform.tfvars
```

**Редагуйте `terraform/terraform.tfvars`:**
```hcl
aws_region   = "eu-west-3"            # Або ваш регіон
project_name = "myapp"

# Просто скопіюйте з кроку 3 вище
app_image_uri = "<ECR_URI_з_кроку_3>"

# БД
db_username = "postgres"
db_password = "SuperSecurePassword123!"  # ⚠️ Змініть!
db_name     = "appdb"

app_port = 3000
```

### 2. Ініціалізація та розгортання

```bash
# Ініціалізуйте Terraform
terraform init

# Перевірте план
terraform plan

# Розгорніть
terraform apply
```

Введіть `yes` коли просить.

### 3. Отримайте URL

```bash
# AppRunner URL
terraform output apprunner_service_url

# Або всі outputs:
terraform output -json
```

### 4. Перевірте з браузера

```
https://<app_url_з_кроку_3>/health
```

Очікуємо статус `healthy` з обох сервісів (DB + Redis).

---

## 🧹 Очистка

### Видалити AWS ресурси:

```bash
cd terraform
terraform destroy
```

### Видалити ECR образ:

```bash
aws ecr batch-delete-image \
  --repository-name terraform-test-app \
  --image-ids imageTag=latest \
  --region eu-west-3
```

### Видалити ECR репо (опціонально):

```bash
aws ecr delete-repository \
  --repository-name terraform-test-app \
  --region eu-west-3 \
  --force
```

---

## 🐛 Частісті проблеми

### ❌ "docker: command not found"
**Рішення:** Встановіть Docker або перевірте, що він у PATH.

### ❌ "terraform init" завис
**Рішення:** Видаліть `.terraform/` та спробуйте знову:
```bash
rm -rf .terraform/
terraform init
```

### ❌ AppRunner не реагує на health check
**Рішення:** Перевірте CloudWatch логи:
```bash
aws logs tail /aws/apprunner/myapp-service/application --follow
```

### ❌ RDS недоступна з AppRunner
**Рішення:** Перевірте Security Group правила:
- DB SG повинна дозволяти port 5432 від AppRunner SG
- Перевірте `data.tf`: `security_groups = [aws_security_group.db_sg.id]`

### ❌ "Rate exceeded" при terraform apply
**Рішення:** AWS лімітує швидкість запитів. Зачекайте хвилину та спробуйте знову.

---

## 📖 Додаткові ресурси

- [AWS AppRunner документація](https://docs.aws.amazon.com/apprunner/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [NestJS гайд](https://docs.nestjs.com/)
- [Docker гайд](https://docs.docker.com/guides/)
