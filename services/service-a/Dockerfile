FROM nginxinc/nginx-unprivileged:1.27-alpine

# ECS Fargate tasks run without a public IP or NAT egress in this design —
# nginx-unprivileged avoids needing root/port-80-bind privileges and keeps
# the image minimal. Custom content replaces the default nginx welcome page
# so the ALB path-routing check is visually obvious during a demo.
COPY html/ /usr/share/nginx/html/
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 8080
