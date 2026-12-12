# Práctica DNS con BIND: servidor primario y secundario

**Autor:** Antonio Torres Pino. 2º DAW, IES Zaidín Vergeles
**Dominio:** `antoniotorres.test`
**Repositorio:** https://github.com/antoniotorrespino/dns-bind-antoniotorres

## Índice
1. [Objetivo](#1-objetivo)
2. [Escenario](#2-escenario)
3. [Instalación de herramientas](#3-instalación-de-herramientas)
4. [Estructura del proyecto](#4-estructura-del-proyecto)
5. [Despliegue con Vagrant](#5-despliegue-con-vagrant)
6. [Configuración de BIND](#6-configuración-de-bind)
7. [Zonas directa e inversa](#7-zonas-directa-e-inversa)
8. [Pruebas de los registros](#8-pruebas-de-los-registros)
9. [Reenvío y caché](#9-reenvío-y-caché)
10. [Transferencia de zona](#10-transferencia-de-zona)
11. [Control de versiones](#11-control-de-versiones)

---

## 1. Objetivo

Configurar un servicio DNS con BIND formado por un servidor primario (ns1) y uno secundario (ns2) para el dominio `antoniotorres.test` en la red `192.168.57.0/24`. Incluye registros A, CNAME, MX y PTR, reenvío de consultas externas a 1.1.1.1 y transferencia de zona permitida solo hacia el secundario. Todo se despliega automáticamente con Vagrant.

## 2. Escenario

| Máquina | IP | Función |
|---|---|---|
| ns1 | 192.168.57.10 | DNS primario (maestro) |
| ns2 | 192.168.57.11 | DNS secundario (esclavo) |
| cliente | 192.168.57.50 | Equipo de pruebas de la misma red |

Registros del dominio:

| Nombre | Tipo | Valor |
|---|---|---|
| server1.antoniotorres.test | A | 192.168.57.100 |
| server2.antoniotorres.test | A | 192.168.57.101 |
| mail.antoniotorres.test | A | 192.168.57.102 |
| www.antoniotorres.test | CNAME | server1.antoniotorres.test |
| antoniotorres.test | MX (10) | mail.antoniotorres.test |

## 3. Instalación de herramientas

Se usan VirtualBox, Vagrant y Git en Windows. Para editar los ficheros se usa Visual Studio Code, guardando siempre en **UTF-8** con saltos de línea **LF**.

![Versiones instaladas](capturas/01-versiones.png)

## 4. Estructura del proyecto

```
dns-bind-antoniotorres/
├── Vagrantfile                 # Define las 3 máquinas virtuales
├── provision/
│   ├── ns1.sh                  # Instala y configura BIND en ns1
│   └── ns2.sh                  # Instala y configura BIND en ns2
├── config/
│   ├── named.conf.options      # Opciones comunes: reenvío, caché, ACL
│   ├── ns1/named.conf.local    # Zonas como maestro
│   ├── ns2/named.conf.local    # Zonas como esclavo
│   ├── db.antoniotorres.test   # Zona directa
│   └── db.192.168.57           # Zona inversa
├── test.sh                     # Script de pruebas
├── capturas/                   # Capturas de la documentación
├── .gitignore                  # Excluye .vagrant/
└── .gitattributes              # Fuerza saltos de línea LF
```

Todos los ficheros de configuración están comentados.

## 5. Despliegue con Vagrant

Para desplegar la práctica basta con ejecutar:

```cmd
vagrant up
```

El `Vagrantfile` crea las tres máquinas con `debian/bookworm64` y ejecuta un script de provisión en cada una. ns1 se define en primer lugar para que arranque antes que ns2, ya que ns2 copia las zonas desde ns1.

Durante la provisión de ns1 se comprueba la sintaxis de las zonas con `named-checkzone`:

![named-checkzone OK](capturas/03-checkzone-ns1.png)

Las tres máquinas funcionando:

![vagrant status](capturas/04-vagrant-status.png)

## 6. Configuración de BIND

### Opciones comunes (`named.conf.options`)

```
acl redlocal { 127.0.0.1; 192.168.57.0/24; };

options {
    recursion yes;
    allow-recursion { redlocal; };
    forwarders { 1.1.1.1; };
    forward only;
    allow-transfer { none; };
    ...
};
```

- `forwarders` / `forward only`: las consultas de dominios ajenos se reenvían a 1.1.1.1.
- `recursion` + `allow-recursion`: solo la red local puede hacer consultas recursivas, y sus respuestas se guardan en caché.
- `allow-transfer { none; }`: por defecto nadie puede descargar las zonas.

### ns1: maestro

```
zone "antoniotorres.test" {
    type master;
    file "/var/lib/bind/db.antoniotorres.test";
    allow-transfer { 192.168.57.11; };
    also-notify { 192.168.57.11; };
};
```

`allow-transfer` permite la transferencia solo a ns2. `also-notify` avisa a ns2 cuando la zona cambia.

### ns2: esclavo

```
zone "antoniotorres.test" {
    type slave;
    file "/var/lib/bind/db.antoniotorres.test";
    masters { 192.168.57.10; };
};
```

ns2 no tiene ficheros de zona propios: los recibe de ns1.

## 7. Zonas directa e inversa

### Zona directa (`db.antoniotorres.test`)

```
@        IN  NS     ns1.antoniotorres.test.
@        IN  NS     ns2.antoniotorres.test.
@        IN  MX     10 mail.antoniotorres.test.
ns1      IN  A      192.168.57.10
ns2      IN  A      192.168.57.11
server1  IN  A      192.168.57.100
server2  IN  A      192.168.57.101
mail     IN  A      192.168.57.102
www      IN  CNAME  server1
```

### Zona inversa (`db.192.168.57`)

```
10   IN  PTR  ns1.antoniotorres.test.
11   IN  PTR  ns2.antoniotorres.test.
100  IN  PTR  server1.antoniotorres.test.
101  IN  PTR  server2.antoniotorres.test.
102  IN  PTR  mail.antoniotorres.test.
```

Los nombres completos terminan en punto (FQDN). Sin él, BIND les añadiría el `$ORIGIN`.

## 8. Pruebas de los registros

El script `test.sh` consulta con `dig` todos los registros en los dos servidores y compara cada respuesta con el valor esperado:

```cmd
vagrant ssh cliente -c "bash /vagrant/test.sh"
```

![test.sh en ns1](capturas/06-test-ns1.png)

![test.sh en ns2](capturas/07-test-ns2.png)

Todas las pruebas dan `[OK]` también en ns2, lo que demuestra que ha recibido las zonas de ns1.

Consulta completa con `dig` del alias `www`. Aparece el CNAME, la IP de server1 y el flag `aa` (respuesta autoritativa):

![dig www](capturas/08-dig-www.png)

Consulta con `nslookup` al servidor secundario:

![nslookup ns2](capturas/09-nslookup-ns2.png)

## 9. Reenvío y caché

Se consulta dos veces un dominio externo (`iana.org`):

```cmd
vagrant ssh cliente -c "dig @192.168.57.10 iana.org +noall +answer +stats; dig @192.168.57.10 iana.org +noall +answer +stats"
```

![Reenvío y caché](capturas/10-reenvio-cache.png)

- **1ª consulta:** ns1 no conoce el dominio y se lo reenvía a 1.1.1.1. Tarda unos milisegundos.
- **2ª consulta:** la respuesta sale de la caché de ns1, con *Query time* de 0 ms y el TTL algo menor.

Configuración de reenvío cargada por BIND:

![forwarders](capturas/11-forwarders.png)

## 10. Transferencia de zona

### Registros del sistema

En ns2 se ve que recibió las zonas de ns1:

![Log ns2](capturas/12-log-transfer-ns2.png)

En ns1 se ve que envió las zonas a ns2 (192.168.57.11):

![Log ns1](capturas/13-log-transfer-ns1.png)

### AXFR desde el secundario: permitido

```cmd
vagrant ssh ns2 -c "dig @192.168.57.10 antoniotorres.test AXFR"
```

![AXFR desde ns2](capturas/14-axfr-ns2-ok.png)

### AXFR desde otro equipo de la red: denegado

```cmd
vagrant ssh cliente -c "dig @192.168.57.10 antoniotorres.test AXFR"
```

![AXFR desde cliente](capturas/15-axfr-cliente-denegado.png)

ns1 registra el rechazo en su log:

![Log denied](capturas/16-log-denied.png)

## 11. Control de versiones

El proyecto se ha ido subiendo a GitHub con un commit por cada parte. El `.gitignore` excluye la carpeta `.vagrant/`, que contiene datos locales de las máquinas, entre ellos claves privadas. Después de `vagrant up` la carpeta no aparece en `git status`:

![Repositorio](capturas/02-repo-github.png)

![gitignore](capturas/05-gitignore-ok.png)