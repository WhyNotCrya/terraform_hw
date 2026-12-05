#cloud-config
users:
  - name: admin
    sudo: 'ALL=(ALL) NOPASSWD:ALL'
    shell: /bin/bash
    ssh-authorized-keys:
      - ${ssh_key}

packages:
  - nginx

write_files:
  - path: /var/www/html/index.html
    content: |
      <!DOCTYPE html>
      <html lang="ru">
      <head>
        <meta charset="utf-8">
        <title>Сервер за балансировщиком</title>
      </head>
      <body>
        <h1>Привет! Я сервер за балансировщиком.</h1>
      </body>
      </html>

runcmd:
  - systemctl enable --now nginx