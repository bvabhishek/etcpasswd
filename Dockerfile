FROM registry.redhat.io/ubi8/ubi:latest

RUN dnf update -y && dnf install -y \
    sudo \
    passwd \
    python3 \
    vim \
    pam \
    && dnf clean all

RUN useradd -m attacker && echo "attacker:attacker" | chpasswd

# Dangerous permissions for vulnerable scenario
RUN chmod 666 /etc/passwd && chmod 666 /etc/shadow

USER attacker
WORKDIR /home/attacker

COPY simplified_passwd_test.py .
COPY etcpassword.txt .

CMD ["/bin/bash"]