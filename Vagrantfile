Vagrant.configure("2") do |config|
  config.vm.box = "bento/ubuntu-22.04"
  config.vm.hostname = "gitlab-server"

  config.vm.network "forwarded_port", guest: 80, host: 8080
  config.vm.network "forwarded_port", guest: 22, host: 2222, id: "ssh"  # explicite
  config.vm.network "private_network", ip: "192.168.56.11"

  config.vm.provider "virtualbox" do |vb|
    vb.memory = "4096"
    vb.cpus = 2
    vb.name = "gitlab-server"
  end

  config.vm.provision "ansible" do |ansible|
    ansible.playbook = "playbooks/gitlab.yml"
    ansible.inventory_path = "inventory/hosts.yml"
    ansible.limit = "gitlab-server"  
    ansible.verbose = "v"
  end
end