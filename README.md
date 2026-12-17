## 申请 ssl

```bash
docker compose run --rm certbot certonly \
    --webroot \
    -w /var/www/certbot \
    -d wiki.songyuyang.com \
    --email songyuyang.dev@gmail.com \
    --agree-tos \
    --non-interactive
```
