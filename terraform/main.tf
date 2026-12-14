# criar rede
resource "openstack_networking_network_v2" "network_studio_hall" {
  name           = "network_studio_hall"
  admin_state_up = "true"
}

# criar subnet
resource "openstack_networking_subnet_v2" "subnet_studio_hall" {
  name       = "subnet_studio_hall"
  network_id = openstack_networking_network_v2.network_studio_hall.id
  cidr       = "10.10.10.0/24"
  ip_version = 4
# verificar essas configurações depois de aplicar terraform destroy
  dns_nameservers = ["10.130.25.10"]
  enable_dhcp     = true
  gateway_ip      = "10.10.10.1"

  allocation_pool {
        start = "10.10.10.10"
        end   = "10.10.10.100"
  }
}

# adicionar roteador
resource "openstack_networking_router_v2" "router_studio_hall" {
  name                = "router_studio_hall"
  admin_state_up      = true
  external_network_id = "d711bdbb-389c-47e8-bfd1-dc4052996b24"
}

# adicionar interface de rede
resource "openstack_networking_router_interface_v2" "router_interface_studio_hall" {
  router_id = openstack_networking_router_v2.router_studio_hall.id
  subnet_id = openstack_networking_subnet_v2.subnet_studio_hall.id
}

# adicionar uma chave publica
resource "openstack_compute_keypair_v2" "ubuntu_devops" {
  name       = "ubuntu_devops"
  public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILtQyaoM0MmYDssK6mw+bFYOBcou+WmcXVEeoborefid ubuntu@devops1"
}

# criar security group
resource "openstack_networking_secgroup_v2" "secgroup_access" {
  name        = "secgroup_access"
  description = "ping e ssh"
}

resource "openstack_networking_secgroup_v2" "secgroup_dbserver" {
  name        = "secgroup_dbserver"
  description = "MySQL Server"
}

resource "openstack_networking_secgroup_v2" "secgroup_webserver" {
  name        = "secgroup_webserver"
  description = "HTTPD Server"
}

resource "openstack_networking_secgroup_rule_v2" "secgroup_rule_ping" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "icmp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = openstack_networking_secgroup_v2.secgroup_access.id
}

resource "openstack_networking_secgroup_rule_v2" "secgroup_rule_ssh" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = openstack_networking_secgroup_v2.secgroup_access.id
}

resource "openstack_networking_secgroup_rule_v2" "secgroup_rule_mysql" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 3306
  port_range_max    = 3306
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = openstack_networking_secgroup_v2.secgroup_dbserver.id
}

resource "openstack_networking_secgroup_rule_v2" "secgroup_rule_web" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 80
  port_range_max    = 80
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = openstack_networking_secgroup_v2.secgroup_webserver.id
}

resource "openstack_networking_secgroup_rule_v2" "secgroup_rule_web_ssl" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 443
  port_range_max    = 443
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = openstack_networking_secgroup_v2.secgroup_webserver.id
}

# criar a vm db
resource "openstack_compute_instance_v2" "instance_db" {
  name            = "instance_db"
  image_id        = "137e552f-5c83-439f-96c3-6a911c9f08da"
  flavor_id       = "d2"
  key_pair        = "ubuntu_devops"
  security_groups = ["default", "secgroup_access", "secgroup_dbserver"]

  block_device {
    uuid                  = "137e552f-5c83-439f-96c3-6a911c9f08da"
    source_type           = "image"
    destination_type      = "local"
    boot_index            = 0
    delete_on_termination = true
  }

  block_device {
    source_type           = "blank"
    destination_type      = "volume"
    volume_size           = 5
    boot_index            = 1
    delete_on_termination = true
  }

  network {
    name = "network_studio_hall"
  }

  depends_on = [
    openstack_networking_subnet_v2.subnet_studio_hall
  ]
}

# aqui nessa aula é adicionado no arquivo mas na outra aula adiona só depois via horizon
resource "openstack_networking_floatingip_v2" "floatip_instance_db" {
  pool    = "public"
}

data "openstack_networking_port_v2" "port_instance_db" {
  device_id = openstack_compute_instance_v2.instance_db.id
}

resource "openstack_networking_floatingip_associate_v2" "floating_ip_port_instance_db" {
  floating_ip = openstack_networking_floatingip_v2.floatip_instance_db.address
  port_id  = data.openstack_networking_port_v2.port_instance_db.id
}

# criar a vm web          
resource "openstack_compute_instance_v2" "instance_web" {
  name            = "instance_web"
  image_id        = "137e552f-5c83-439f-96c3-6a911c9f08da"
  flavor_id       = "d3"
  key_pair        = "ubuntu_devops"
  security_groups = ["default", "secgroup_access", "secgroup_webserver"]

  block_device {
    uuid                  = "137e552f-5c83-439f-96c3-6a911c9f08da"
    source_type           = "image"
    destination_type      = "local"
    boot_index            = 0
    delete_on_termination = true
  }

  block_device {
    source_type           = "blank"
    destination_type      = "volume"
    volume_size           = 5
    boot_index            = 1
    delete_on_termination = true
  }

  network {
    name = "network_studio_hall"
  }

  depends_on = [
    openstack_networking_subnet_v2.subnet_studio_hall
  ]
}

# aqui nessa aula é adicionado no arquivo mas na outra aula adiona só depois via horizon
resource "openstack_networking_floatingip_v2" "floatip_instance_web" {
  pool    = "public"
}

data "openstack_networking_port_v2" "port_instance_web" {
  device_id = openstack_compute_instance_v2.instance_web.id
}

resource "openstack_networking_floatingip_associate_v2" "floating_ip_port_instance_web" {
  floating_ip = openstack_networking_floatingip_v2.floatip_instance_web.address
  port_id  = data.openstack_networking_port_v2.port_instance_web.id
}
