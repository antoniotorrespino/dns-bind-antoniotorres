# =====================================================================
# Vagrantfile - Práctica DNS con BIND (dominio antoniotorres.test)
# Despliega 3 máquinas Debian en la red privada 192.168.57.0/24:
#   - ns1     (192.168.57.10): servidor DNS primario (maestro)
#   - ns2     (192.168.57.11): servidor DNS secundario (esclavo)
#   - cliente (192.168.57.50): equipo de la red para hacer pruebas
# =====================================================================

Vagrant.configure("2") do |config|

  # Imagen base que usan las tres máquinas: Debian 12 (Bookworm)
  config.vm.box = "debian/bookworm64"

  # ---------------- Servidor DNS primario ----------------
  # Se define el primero para que arranque antes que ns2,
  # ya que ns2 copia las zonas desde él.
  config.vm.define "ns1" do |ns1|
    ns1.vm.hostname = "ns1"
    ns1.vm.network "private_network", ip: "192.168.57.10"
    ns1.vm.provision "shell", path: "provision/ns1.sh"
  end

  # ---------------- Servidor DNS secundario ----------------
  config.vm.define "ns2" do |ns2|
    ns2.vm.hostname = "ns2"
    ns2.vm.network "private_network", ip: "192.168.57.11"
    ns2.vm.provision "shell", path: "provision/ns2.sh"
  end

  # ---------------- Cliente de pruebas ----------------
  # Solo necesita dig (paquete dnsutils). Sirve para comprobar que
  # la transferencia de zona (AXFR) se deniega desde otro equipo.
  config.vm.define "cliente" do |cliente|
    cliente.vm.hostname = "cliente"
    cliente.vm.network "private_network", ip: "192.168.57.50"
    cliente.vm.provision "shell", inline: "apt-get update && apt-get install -y dnsutils"
  end

end