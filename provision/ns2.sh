#!/bin/bash
# =====================================================================
# provision/ns2.sh - Instala y configura BIND en ns2 (DNS secundario)
# ns2 no copia ficheros de zona: los recibe de ns1 por transferencia
# =====================================================================

# Instalar el servidor BIND y las herramientas de consulta (dig, nslookup)
apt-get update
apt-get install -y bind9 dnsutils

# Copiar la configuración de BIND: opciones comunes + zonas de esclavo
cp /vagrant/config/named.conf.options /etc/bind/named.conf.options
cp /vagrant/config/ns2/named.conf.local /etc/bind/named.conf.local

# Comprobar que la configuración no tiene errores de sintaxis
named-checkconf

# Reiniciar BIND: al arrancar pide las zonas a ns1 (192.168.57.10)
systemctl restart named