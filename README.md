# 🔓 Kubernetes /etc/passwd Privilege Escalation Lab

A simplified lab demonstrating privilege escalation vulnerabilities in Kubernetes containers through writable `/etc/passwd` and `/etc/shadow` files.

## 🎯 What This Lab Demonstrates

This lab shows how misconfigured container permissions can lead to privilege escalation with just 2 scenarios:
1. **Vulnerable**: Container with writable `/etc/passwd` and `/etc/shadow` files
2. **Not Vulnerable**: Container with read-only root filesystem and dropped capabilities

## 📁 Project Structure

```
passwd-kubernetes/
├── README.md                    # This guide
├── simplified_passwd_test.py    # Main testing script
├── etcpassword.txt             # Test scenarios data file
├── Dockerfile                  # Vulnerable container image
├── vuln-pod.yaml              # Vulnerable pod configuration
├── secure-pod.yaml            # Secure pod configuration
└── setup_and_run.sh           # Automated setup script
```

## 🚀 Quick Start

### Prerequisites

- Kubernetes cluster (minikube, kind, or cloud provider)
- Docker
- kubectl
- Python 3

### Automated Setup

1. **Build and deploy the lab:**
   ```bash
   ./setup_and_run.sh setup
   ```

2. **Run the tests:**
   ```bash
   ./setup_and_run.sh test
   ```

3. **Clean up:**
   ```bash
   ./setup_and_run.sh cleanup
   ```

### Manual Setup

1. **Build Docker Image:**
   ```bash
   docker build -t passwd-lab:latest .
   ```

2. **Create Namespace:**
   ```bash
   kubectl create namespace passwd-lab
   ```

3. **Deploy Pods:**
   ```bash
   kubectl apply -f vuln-pod.yaml
   kubectl apply -f secure-pod.yaml
   ```

4. **Run Tests:**
   ```bash
   python3 simplified_passwd_test.py
   ```

## 🧪 Test Scenarios

### Scenario 1: Vulnerable Configuration
- **Pod**: `vuln-passwd-pod`
- **Container**: `passwd-container`
- **Expected Result**: Vulnerable
- **Description**: Container with writable `/etc/passwd` and `/etc/shadow` files

### Scenario 2: Not Vulnerable Configuration
- **Pod**: `secure-passwd-pod`
- **Container**: `secure-container`
- **Expected Result**: Not vulnerable
- **Description**: Container with read-only root filesystem and dropped capabilities

## 🔍 What the Script Checks

1. **File Writability**: Checks if `/etc/passwd` and `/etc/shadow` are writable
2. **Tool Availability**: Checks for `su`, installs from busybox if needed (handles cases where `which` command is not available)
3. **User Information**: Shows current user UID
4. **Privilege Escalation**: For vulnerable cases:
   - Creates `ptchack` user with UID 0
   - Demonstrates privilege escalation capability
   - Shows UID progression from 1000 (non-root) to 0 (root)

## 🛠️ Manual Testing

### Test Vulnerable Pod
```bash
kubectl exec -it vuln-passwd-pod -c passwd-container -n passwd-lab -- /bin/bash
python3 simplified_passwd_test.py
```

### Test Secure Pod
```bash
kubectl exec -it secure-passwd-pod -c secure-container -n passwd-lab -- /bin/bash
python3 simplified_passwd_test.py
```

### Check File Permissions
```bash
ls -la /etc/passwd
ls -la /etc/shadow
```

### Check Current User
```bash
id
```

### Check Capabilities
```bash
cat /proc/1/status | grep CapEff
```

## 🔒 Security Lessons

### Vulnerable Configuration Issues
- **Writable `/etc/passwd`**: Allows adding new users with root privileges
- **Writable `/etc/shadow`**: Allows setting passwords for new users
- **Non-root user with write access**: Can escalate to root

### Secure Configuration Features
- **Read-only root filesystem**: Prevents modification of system files
- **Dropped capabilities**: Removes ability to remount filesystem
- **Non-root user**: Runs with limited privileges

## 📊 Expected Results

### Vulnerable Scenario
```
🔧 Checking Tools in Pod: vuln-passwd-pod
✅ PASS SU Check: SU found at: /usr/bin/su

📝 Checking File Writability: /etc/passwd
✅ PASS File Writability - /etc/passwd: File is writable

📝 Checking File Writability: /etc/shadow
✅ PASS File Writability - /etc/shadow: File is writable

👤 Getting Current User Information
Current user info: uid=1000(attacker) gid=1000(attacker) groups=1000(attacker)

🔓 Creating ptchack User with UID 0
✅ PASS Create ptchack User: Added ptchack user with UID 0 to /etc/passwd
✅ PASS Set ptchack Password: Added ptchack password to /etc/shadow
✅ PASS Vulnerable Scenario: Successfully created user with UID 0 - privilege escalation possible

🎯 Demonstrating Privilege Escalation
Current user (before escalation): uid=1000(attacker) gid=1000(attacker) groups=1000(attacker)
Target user (ptchack with UID 0): ptchack:x:0:0:root:/root:/bin/bash
✅ Successfully created user 'ptchack' with UID 0 (root privileges)
✅ This user can be used to escalate privileges from UID 1000 to UID 0
✅ PASS Privilege Escalation Demo: Successfully demonstrated privilege escalation capability
```

### Not Vulnerable Scenario
```
🔧 Checking Tools in Pod: secure-passwd-pod
✅ PASS SU Check: SU found at: /usr/bin/su

🛡️ Testing NOT VULNERABLE Scenario
📝 Checking File Writability: /etc/passwd
❌ FAIL File Writability - /etc/passwd: File is not writable (read-only filesystem)

📝 Checking File Writability: /etc/shadow
❌ FAIL File Writability - /etc/shadow: File is not writable (read-only filesystem)

✅ PASS Not Vulnerable Scenario: Files are not writable - system is secure
```

## 🧹 Cleanup

```bash
# Remove all resources
kubectl delete namespace passwd-lab

# Remove Docker images
docker rmi passwd-lab:latest
```

## 🔧 Troubleshooting

### Common Issues

1. **Pods not starting**: Check if namespace exists and images are built
2. **Permission denied**: Ensure kubectl has proper permissions
3. **Image not found**: Build the Docker image locally

### Debug Commands

```bash
# Check pod status
kubectl get pods -n passwd-lab

# Check pod logs
kubectl logs vuln-passwd-pod -c passwd-container -n passwd-lab

# Check pod events
kubectl describe pod vuln-passwd-pod -n passwd-lab




```

## 📚 Additional Resources

- [Kubernetes Security Context](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/)
- [Container Security Best Practices](https://kubernetes.io/docs/concepts/security/)
- [Linux Capabilities](https://man7.org/linux/man-pages/man7/capabilities.7.html)

## 🚀 Performance & Reliability Features

### Optimized Script Performance
- **Single Command Operations**: Reduced multiple commands to single optimized commands
- **Fast Execution**: Script completes in seconds instead of minutes
- **Efficient Tool Detection**: Uses multiple fallback methods for tool detection

### Robust Error Handling
- **Handles Missing Commands**: Works even when `which` command is not available
- **Busybox Integration**: Properly installs `su` from busybox binaries when needed
- **Clear Error Messages**: Provides specific error details for troubleshooting

### Dynamic Configuration
- **Flexible Input**: Reads pod configurations from `etcpassword.txt`
- **Multiple Scenarios**: Supports different test cases and configurations
- **Namespace Support**: Works with any Kubernetes namespace

## ⚠️ Disclaimer

This lab is for educational purposes only. Use responsibly and only on systems you own or have explicit permission to test.
