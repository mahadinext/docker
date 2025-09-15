#!/bin/sh

# Create the servers.json file
mkdir -p /var/lib/pgadmin/storage/admin@admin.com/
cp /postgresql/pgadmin-init/servers.json /var/lib/pgadmin/storage/admin@admin.com/servers.json

# Execute the original entrypoint
/entrypoint.sh
