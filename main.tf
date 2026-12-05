#провайдер
terraform {
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = ">= 0.95.0"
    }
  }
}

 provider "yandex" {
  token     = var.token
  cloud_id  = var.cloud_id
  folder_id = var.folder_id
  zone      = var.zone
}

#сети/подсети

 resource "yandex_vpc_network" "net" {
  name = "hw-net"
}

 resource "yandex_vpc_subnet" "subnet" {
  name           = "hw-subnet"
  zone           = var.zone
  network_id     = yandex_vpc_network.net.id
  v4_cidr_blocks = ["192.168.10.0/24"]
}

#безопасность

 resource "yandex_vpc_security_group" "web-sg" {
  name       = "web-sg"
  network_id = yandex_vpc_network.net.id

  ingress {
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]   # разрешить HTTP и healthcheck-трафик
  }

  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]   # SSH чтобы зайти на машину и проверить
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]   # исходящий трафик (apt install nginx)
  }
}

#ВМ

 resource "yandex_compute_instance" "web" {
  count = 2          # <- создаст web[0] и web[1]

  name        = "web-${count.index + 1}"   # получат имена web-1 и web-2
  hostname    = "web-${count.index + 1}"
  platform_id = "standard-v3"

  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20   # 20% CPU
  }

  boot_disk {
    initialize_params {
      image_id = var.image_id
      size     = 10
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.subnet.id
    nat                = true   # выдаёт каждой ВМ публичный IP
    security_group_ids = [yandex_vpc_security_group.web-sg.id]
  }

  metadata = {
    user-data = templatefile("${path.module}/cloud-init.yaml.tpl", {
      ssh_key = var.ssh_public_key
    })
  }
}

 resource "yandex_lb_target_group" "tg" {
  name = "web-target-group"

  dynamic "target" {
    for_each = yandex_compute_instance.web
    content {
      subnet_id = yandex_vpc_subnet.subnet.id
      address   = target.value.network_interface[0].ip_address
    }
  }
}

 resource "yandex_lb_network_load_balancer" "nlb" {
  name = "web-nlb"

  listener {
    name                = "http-listener"
    port                = 80    # снаружи слушаем 80
    protocol            = "tcp"
    external_address_spec {     # вместо external_ip_address = true
      ip_version = "ipv4"       # публичный IPv4 выделится автоматически
    }
  }

  attached_target_group {
    target_group_id = yandex_lb_target_group.tg.id

    healthcheck {
      name                = "http-healthcheck"
      interval            = 2
      timeout             = 1
      healthy_threshold   = 3
      unhealthy_threshold = 3
      http_options {
        port = 80
        path = "/"
      }
    }
  }

  depends_on = [yandex_compute_instance.web]
}

 output "external_ip_web" {
  value = [for vm in yandex_compute_instance.web : vm.network_interface[0].nat_ip_address]
}

 output "nlb_ip" {
  value = one(yandex_lb_network_load_balancer.nlb.listener[*].external_address_spec[*].address)
}