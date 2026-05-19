FROM nginx:1.27-alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY gomoku.html /usr/share/nginx/html/index.html
COPY gomoku.html /usr/share/nginx/html/gomoku.html

EXPOSE 8080

CMD ["nginx", "-g", "daemon off;"]
