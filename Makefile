.PHONY: up down tf-init tf-apply tf-destroy app

up:
	docker compose up -d --build

down:
	docker compose down -v

tf-init:
	cd terraform && terraform init

tf-apply:
	cd terraform && terraform apply -auto-approve

tf-destroy:
	cd terraform && terraform destroy -auto-approve

app:
	python app/app.py
