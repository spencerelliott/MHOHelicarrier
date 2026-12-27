FROM docker.io/library/alpine

RUN apk update
RUN apk add git dotnet10-sdk sqlite caddy bash curl

RUN mkdir /mho

WORKDIR /mho

# Make sure we download the latest code
ARG CACHEBUST

# Clone the latest version of the server into the container
RUN git clone ${GIT_URL}
WORKDIR MHServerEmu

RUN echo "Checking out branch ${SERVER_BRANCH} from ${GIT_URL}"
RUN git checkout $SERVER_BRANCH

# Build the server into a fixed folder so the paths below don't depend on the
# .NET version or platform that the server's projects currently target
RUN dotnet build src/MHServerEmu/MHServerEmu.csproj --output /mho/server

# Allow servers that target an older .NET version to run on the installed one
ENV DOTNET_ROLL_FORWARD=Major

WORKDIR /mho

# Copy the necessary files over
COPY data/Calligraphy.sip /mho/server/Data/Game/
COPY data/mu_cdata.sip /mho/server/Data/Game/

# Copy the configuration
COPY data/Config.IgnoreSessionToken.JSON.ini /mho/server/Config.ini
# COPY data/Config.IgnoreSessionToken.ini /mho/server/Config.ini
# COPY data/Config.Default.ini /mho/server/Config.ini

# Copy Linux SQLite interop files, but only for servers that don't already get
# them from NuGet. Overwriting the NuGet version would crash the server.
COPY data/sqlite/ /mho/sqlite/
RUN [ -d server/runtimes/linux-x64 ] || cp sqlite/* server/

# Copy necessary files to host the server
ADD web/ /mho/web

COPY Caddyfile /mho/Caddyfile

COPY server.sh /mho/server.sh
RUN chmod +x /mho/server.sh

RUN mkdir /mho/player_data

ENTRYPOINT ["bash", "server.sh"]

