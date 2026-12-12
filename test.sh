#!/bin/bash
# =====================================================================
# test.sh - Pruebas de todos los registros del DNS de antoniotorres.test
# Se ejecuta desde la VM cliente:
#     vagrant ssh cliente -c "bash /vagrant/test.sh"
# Pregunta a los dos servidores (ns1 y ns2) y compara cada respuesta
# con el valor esperado
# =====================================================================

DOMINIO="antoniotorres.test"

# Muestra [OK] si el resultado obtenido coincide con el esperado
# $1 = qué se prueba   $2 = resultado obtenido   $3 = resultado esperado
comprobar() {
    if [ "$2" == "$3" ]; then
        echo "[OK]    $1 -> $2"
    else
        echo "[FALLO] $1 -> obtenido: '$2' | esperado: '$3'"
    fi
}

# Se repiten las pruebas en ns1 (primario) y ns2 (secundario)
for SERVIDOR in 192.168.57.10 192.168.57.11; do
    echo "================ Servidor DNS: $SERVIDOR ================"

    echo "--- Registros A ---"
    comprobar "ns1.$DOMINIO"     "$(dig @$SERVIDOR +short ns1.$DOMINIO A)"     "192.168.57.10"
    comprobar "ns2.$DOMINIO"     "$(dig @$SERVIDOR +short ns2.$DOMINIO A)"     "192.168.57.11"
    comprobar "server1.$DOMINIO" "$(dig @$SERVIDOR +short server1.$DOMINIO A)" "192.168.57.100"
    comprobar "server2.$DOMINIO" "$(dig @$SERVIDOR +short server2.$DOMINIO A)" "192.168.57.101"
    comprobar "mail.$DOMINIO"    "$(dig @$SERVIDOR +short mail.$DOMINIO A)"    "192.168.57.102"

    echo "--- Alias (CNAME) ---"
    comprobar "www.$DOMINIO" "$(dig @$SERVIDOR +short www.$DOMINIO CNAME)" "server1.$DOMINIO."

    echo "--- Correo (MX) ---"
    comprobar "MX de $DOMINIO" "$(dig @$SERVIDOR +short $DOMINIO MX)" "10 mail.$DOMINIO."

    echo "--- Zona inversa (PTR) ---"
    comprobar "192.168.57.10"  "$(dig @$SERVIDOR +short -x 192.168.57.10)"  "ns1.$DOMINIO."
    comprobar "192.168.57.11"  "$(dig @$SERVIDOR +short -x 192.168.57.11)"  "ns2.$DOMINIO."
    comprobar "192.168.57.100" "$(dig @$SERVIDOR +short -x 192.168.57.100)" "server1.$DOMINIO."
    comprobar "192.168.57.101" "$(dig @$SERVIDOR +short -x 192.168.57.101)" "server2.$DOMINIO."
    comprobar "192.168.57.102" "$(dig @$SERVIDOR +short -x 192.168.57.102)" "mail.$DOMINIO."

    # NS y SOA solo se muestran, porque el orden de la respuesta puede variar
    echo "--- Servidores de nombres (NS) ---"
    dig @$SERVIDOR +short $DOMINIO NS
    echo "--- SOA ---"
    dig @$SERVIDOR +short $DOMINIO SOA
    echo
done