#!/bin/bash

ROLE=$1
MASTER_IP=192.168.56.10
JOIN_CMD_FILE=/vagrant/scripts/join_command.sh

echo "[TASK 1] Disable swap"
swapoff -a
sed -i '/ swap / s/^/#/' /etc/fstab

echo "[TASK 2] Configure kernel modules and sysctl"
modprobe br_netfilter
cat <<EOF | tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-ip6tables = 1
net.bridge.bridge-nf-call-iptables = 1
net.ipv4.ip_forward = 1
EOF
sysctl --system

echo "[TASK 3] Install containerd"
apt-get update
apt-get install -y containerd apt-transport-https curl

mkdir -p /etc/containerd
containerd config default | tee /etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

systemctl restart containerd
systemctl enable containerd

echo "[TASK 4] Install Kubernetes components"

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.28/deb/ /" | sudo tee /etc/apt/sources.list.d/kubernetes.list
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.28/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
sudo apt update
sudo apt install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl

if [ "$ROLE" == "master" ]; then
  echo "[TASK 5] Initialize Kubernetes master"
  kubeadm init --apiserver-advertise-address=$MASTER_IP --pod-network-cidr=192.168.0.0/16

  echo "[TASK 6] Set up kubeconfig for vagrant user"
  mkdir -p /home/vagrant/.kube
  cp -i /etc/kubernetes/admin.conf /home/vagrant/.kube/config
  chown vagrant:vagrant /home/vagrant/.kube/config

  echo "[TASK 7] Install Calico CNI"
  su - vagrant -c "kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/calico.yaml"

  echo "[TASK 8] Save join command for workers"
  kubeadm token create --print-join-command > $JOIN_CMD_FILE
  chmod +x $JOIN_CMD_FILE

else
  echo "[TASK 9] Waiting for join command"
  while [ ! -f $JOIN_CMD_FILE ]; do
    sleep 10
  done

  echo "[TASK 10] Join worker to cluster"
  bash $JOIN_CMD_FILE
fi
