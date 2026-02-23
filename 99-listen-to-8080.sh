#!/bin/sh
# listen on 8080
# since access to http://localhost:8080/cwd will give a 301 and show:
# Location: http://localhost/cwd/ instead of
# Location: http://localhost:8080/cwd/

sed  -i -E 's,listen       80;,listen       8080;,' /etc/nginx/conf.d/default.conf
