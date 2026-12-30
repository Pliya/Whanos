FROM jenkins/jenkins:lts

USER root

RUN apt-get update && \
    apt-get install -y docker.io git curl openssh-client \
    apt-transport-https ca-certificates gnupg lsb-release \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

RUN curl -sL https://aka.ms/InstallAzureCLIDeb | bash

RUN curl -LO "https://storage.googleapis.com/kubernetes-release/release/$(curl -s https://storage.googleapis.com/kubernetes-release/release/stable.txt)/bin/linux/amd64/kubectl" \
    && install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl \
    && rm kubectl

RUN curl -L https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -o /usr/bin/yq \
&& chmod +x /usr/bin/yq

RUN jenkins-plugin-cli --plugins \
    cloudbees-folder:latest \
    configuration-as-code:latest \
    credentials:latest \
    ssh-credentials:latest \
    github:latest \
    instance-identity:latest \
    job-dsl:latest \
    script-security:latest \
    structs:latest \
    git:latest \
    docker-workflow:latest \
    workflow-aggregator:latest \
    kubernetes:latest \
    ws-cleanup:latest \
    docker-plugin:latest

COPY jenkins/casc.yml /var/jenkins_home/casc.yml
COPY jenkins/dsl/ /var/jenkins_home/dsl/
COPY jenkins/init.groovy.d /usr/share/jenkins/ref/init.groovy.d/
COPY jenkins/scripts /var/jenkins_home/scripts/
COPY images /var/jenkins_home/images

RUN chown jenkins:jenkins /var/jenkins_home/casc.yml
RUN chown -R jenkins:jenkins /var/jenkins_home/dsl
RUN chmod +x /var/jenkins_home/scripts/*.sh

RUN mkdir -p /var/jenkins_home/.ssh && \
    ssh-keyscan -H github.com >> /var/jenkins_home/.ssh/known_hosts 2>/dev/null && \
    chown -R jenkins:jenkins /var/jenkins_home/.ssh && \
    chmod 700 /var/jenkins_home/.ssh && \
    chmod 600 /var/jenkins_home/.ssh/known_hosts || true

USER jenkins

ENV PLUGINS_FORCE_LOAD=job-dsl
ENV CASC_JENKINS_CONFIG=/var/jenkins_home/casc.yml


EXPOSE 8080 50000
