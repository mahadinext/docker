# docker/postgresql/pgadmin/Dockerfile
FROM dpage/pgadmin4

# Switch to the root user to create directories and change permissions
USER root

# Create the initialization directory
RUN mkdir -p /pgadmin-init

# Copy initialization scripts
COPY pgadmin-init/servers.json /pgadmin-init/servers.json
COPY pgadmin-init/setup.sh /pgadmin-init/setup.sh

# Change permissions
RUN chmod +x /pgadmin-init/setup.sh

# Switch back to the pgadmin default user
USER pgadmin

ENTRYPOINT ["/pgadmin-init/setup.sh"]
