# -*- mode: ruby -*-
Vagrant.configure("2") do |config|
  nodes = [
    { :name => "master", :ip => "192.168.56.10" },
    { :name => "worker1", :ip => "192.168.56.11" },
    { :name => "worker2", :ip => "192.168.56.12" }
  ]

  config.vm.box = "ubuntu/jammy64"

  nodes.each do |node|
    config.vm.define node[:name] do |node_config|
      node_config.vm.hostname = node[:name]
      node_config.vm.network "private_network", ip: node[:ip]
      node_config.vm.provider "virtualbox" do |vb|
        vb.memory = 2048
        vb.cpus = 2
      end
      node_config.vm.provision "shell", path: "scripts/kube-install.sh", args: node[:name]
    end
  end
end
