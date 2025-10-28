# 🔓 Kubernetes /etc/passwd Privilege Escalation Lab

A comprehensive lab demonstrating privilege escalation vulnerabilities in Kubernetes containers through writable `/etc/passwd` and `/etc/shadow` files, with both vulnerable and secure configurations.

## 🎯 What This Lab Demonstrates

This lab shows how misconfigured container permissions can lead to privilege escalation with 2 scenarios:
1. **Vulnerable**: Container with writable `/etc/passwd` and `/etc/shadow` files
2. **Secure**: Container with read-only root filesystem and dropped capabilities

## 📁 Project Structure

```
passwd-kubernetes-lab/
├── README.md                    # This guide
├── simplified_passwd_test.py    # Main testing script
├── etcpassword.txt             # Test scenarios data file
├── Dockerfile                  # Container image definition
├── vuln-pod.yaml              # Vulnerable pod configuration
├── secure-pod.yaml            # Secure pod configuration
├── setup_and_run.sh           # Automated setup script
└── buildconfig.yaml           # OpenShift BuildConfig (auto-generated)
```

## 🚀 Quick Start

### Prerequisites

- **OpenShift Cluster** (recommended) or Kubernetes cluster
- **oc** (OpenShift CLI) or **kubectl** (Kubernetes CLI)
- **Git** (for cloning the repository)

### Step 1: Clone the Repository

```bash
git clone <your-github-repo-url>
cd passwd-kubernetes-lab
```

### Step 2: Automated Setup (Recommended)

The `setup_and_run.sh` script handles everything automatically:

```bash
# Complete setup and test
./setup_and_run.sh setup

# Or run individual steps
./setup_and_run.sh build    # Build image only
./setup_and_run.sh deploy   # Deploy pods only
./setup_and_run.sh test     # Run tests only
./setup_and_run.sh status   # Check pod status
./setup_and_run.sh cleanup  # Remove everything
```

### Step 3: Manual Setup (Alternative)

If you prefer manual control:

```bash
# 1. Create namespace
oc create namespace passwd-lab

# 2. Create ImageStream (OpenShift only)
oc create imagestream passwd-lab -n passwd-lab

# 3. Create BuildConfig (OpenShift only)
cat > buildconfig.yaml << 'EOF'
apiVersion: build.openshift.io/v1
kind: BuildConfig
metadata:
  name: passwd-lab-build
  namespace: passwd-lab
spec:
  source:
    type: Binary
    binary: {}
  strategy:
    type: Docker
    dockerStrategy:
      dockerfilePath: Dockerfile
  output:
    to:
      kind: ImageStreamTag
      name: passwd-lab:latest
  triggers: []
EOF
oc create -f buildconfig.yaml

# 4. Build image
oc start-build passwd-lab-build -n passwd-lab --from-dir=. --follow

# 5. Deploy pods
oc create -f vuln-pod.yaml
oc create -f secure-pod.yaml

# 6. Wait for pods to be ready
oc wait --for=condition=Ready pod/vuln-passwd-pod -n passwd-lab --timeout=300s
oc wait --for=condition=Ready pod/secure-passwd-pod -n passwd-lab --timeout=300s

# 7. Run tests
oc exec -it vuln-passwd-pod -n passwd-lab -- python3 simplified_passwd_test.py
oc exec -it secure-passwd-pod -n passwd-lab -- python3 simplified_passwd_test.py
```

## 🧪 Test Scenarios

### Scenario 1: Vulnerable Configuration
- **Pod**: `vuln-passwd-pod`
- **Container**: `passwd-container`
- **Expected Result**: Vulnerable
- **Description**: Container with writable `/etc/passwd` and `/etc/shadow` files

### Scenario 2: Secure Configuration
- **Pod**: `secure-passwd-pod`
- **Container**: `secure-container`
- **Expected Result**: Not vulnerable
- **Description**: Container with read-only root filesystem and dropped capabilities

## 🔍 What the Script Checks

1. **File Writability**: Checks if `/etc/passwd` and `/etc/shadow` are writable
2. **Tool Availability**: Checks for `su`, installs from busybox if needed
3. **User Information**: Shows current user UID
4. **Privilege Escalation**: For vulnerable cases:
   - Creates `ptchack` user with UID 0
   - Demonstrates privilege escalation capability
   - Shows UID progression from 1000 (non-root) to 0 (root)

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

### Secure Scenario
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

## 🛠️ Manual Testing Commands

### Test Vulnerable Pod
```bash
oc exec -it vuln-passwd-pod -n passwd-lab -- /bin/bash
python3 simplified_passwd_test.py
```

### Test Secure Pod
```bash
oc exec -it secure-passwd-pod -n passwd-lab -- /bin/bash
python3 simplified_passwd_test.py
```

### Check File Permissions
```bash
oc exec -it vuln-passwd-pod -n passwd-lab -- ls -la /etc/passwd
oc exec -it vuln-passwd-pod -n passwd-lab -- ls -la /etc/shadow
```

### Check Current User
```bash
oc exec -it vuln-passwd-pod -n passwd-lab -- id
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

## 🧹 Cleanup

```bash
# Remove all resources
./setup_and_run.sh cleanup

# Or manually
oc delete namespace passwd-lab
```

## 🔧 Troubleshooting

### Common Issues

1. **Pods not starting**: Check if namespace exists and images are built
2. **Permission denied**: Ensure oc/kubectl has proper permissions
3. **Image not found**: Build the Docker image using the BuildConfig
4. **Connection issues**: Check cluster connectivity with `oc cluster-info`

### Debug Commands

```bash
# Check pod status
oc get pods -n passwd-lab

# Check pod logs
oc logs vuln-passwd-pod -n passwd-lab

# Check pod events
oc describe pod vuln-passwd-pod -n passwd-lab

# Check build status
oc get builds -n passwd-lab

# Check imagestream
oc get imagestream -n passwd-lab
```

## 📚 Additional Resources

- [Kubernetes Security Context](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/)
- [Container Security Best Practices](https://kubernetes.io/docs/concepts/security/)
- [Linux Capabilities](https://man7.org/linux/man-pages/man7/capabilities.7.html)
- [OpenShift BuildConfig](https://docs.openshift.com/container-platform/4.12/cicd/builds/understanding-buildconfigs.html)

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

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.