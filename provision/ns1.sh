#!/bin/bash
# =====================================================================
# provision/ns1.sh - Instala y configura BIND en ns1 (DNS primario)
# Vagrant lo ejecuta como root la primera vez que se crea la máquina.
# La carpeta del proyecto aparece dentro de la VM como /vagrant
# =====================================================================

# Instalar el servidor BIND y las herramientas de consulta (dig, nslookup)
apt-get update
apt-get install -y bind9 dnsutils

# Copiar la configuración de BIND: opciones comunes + zonas de maestro
cp /vagrant/config/named.conf.options /etc/bind/named.conf.options
cp /vagrant/config/ns1/named.conf.local /etc/bind/named.conf.local

# Copiar los ficheros de zona y dárselos al usuario bind para que pueda leerlos
cp /vagrant/config/db.antoniotorres.test /var/lib/bind/
cp /vagrant/config/db.192.168.57 /var/lib/bind/
chown bind:bind /var/lib/bind/db.*

# Comprobar que la configuración y las zonas no tienen errores de sintaxis
named-checkconf
named-checkzone antoniotorres.test /var/lib/bind/db.antoniotorres.test
named-checkzone 57.168.192.in-addr.arpa /var/lib/bind/db.192.168.57

# Reiniciar BIND para que cargue la configuración nueva
systemctl restart named