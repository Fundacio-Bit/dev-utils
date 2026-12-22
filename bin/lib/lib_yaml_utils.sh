#!/usr/bin/env bash

#### Description: Loads environment variables from .env file
#### The script defines functions to check the operating system, check if Docker and R are available, and load environment variables from a .env file.
#### The script is intended to be sourced by other scripts that need to load environment variables and check
#### Written by: Guillermo de Ignacio - gdeignacio on 01-2023

# Revision 2024-08-01
# Revision 2024-08-01: Updated to load environment variables from .env file and check if Docker and R are available.
# Revision 2026-05-26: Minor updates and improvements


#### THIS FILE USED TO BE SOURCED. THINK TWICE BEFORE UPDATE.
#### EXECUTING BY YOURSELF WILL ONLY TAKE EFFECT IN YOUR CURRENT SHELL.

###################################
###   LOAD YAML UTILS           ###
###################################


##################################################################
##################################################################

lib_yaml_utils.check_yaml(){

    local cmnd=yq
    
    # echo ""
    # echo "Checking ${cmnd} settings ..."
    
    local yaml_yq=/dev/null
    if  command -v ${cmnd} &> /dev/null; then
        yaml_yq=$(command -v $cmnd)
    fi

    echo "${yaml_yq}"
}


##################################################################
##################################################################

lib_yaml_utils.get_yaml_key(){
    
    local yaml_file="$1"
    local yaml_key="$2"
    local default_value="$3"

    if [ -z "$yaml_file" ] || [ -z "$yaml_key" ]; then
        echo "Usage: lib_yaml_utils.get_yaml_key <yaml_file> <yaml_key> [default_value]" >&2
        return 2
    fi

    if [ ! -f "$yaml_file" ]; then
        echo "Error: YAML file not found: $yaml_file" >&2
        return 1
    fi

    local yaml_bin
    yaml_bin=$(lib_yaml_utils.check_yaml)
    if [ -z "$yaml_bin" ] || [ "$yaml_bin" = "/dev/null" ]; then
        echo "Error: yq not found in PATH" >&2
        return 127
    fi
 
    echo "[$(date +"%Y-%m-%d %T")] Reading key '$yaml_key' from $yaml_file..." >&2

    # Build a safe yq path expression that supports keys with dashes or special chars.
    local yaml_expr
    if [[ "$yaml_key" == .* ]] || [[ "$yaml_key" == \[* ]]; then
        yaml_expr="$yaml_key"
    else
        local key_parts key_part escaped_part
        IFS='.' read -r -a key_parts <<< "$yaml_key"
        yaml_expr='.'
        for key_part in "${key_parts[@]}"; do
            escaped_part=${key_part//\"/\\\"}
            yaml_expr+="[\"${escaped_part}\"]"
        done
    fi

    # Read key using yq v4 syntax and return empty string when key is missing/null.
    local value
    value=$("$yaml_bin" eval "${yaml_expr} // \"\"" - < "$yaml_file")
    local status=$?

    echo "[$(date +"%Y-%m-%d %T")] Read value '$value' for key '$yaml_key' from $yaml_file" >&2


    if [ $status -ne 0 ]; then
        echo "Error: Unable to read key '$yaml_key' from $yaml_file" >&2
        return $status
    fi

    if [ -z "$value" ]; then
        if [ -n "$default_value" ]; then
            echo "$default_value"
            return 0
        fi
        return 3
    fi
  
    echo "$value"
}


##################################################################
##################################################################


lib_yaml_utils.value_to_env(){
    
    local key="$1"
    local value="$2"
    
    if [ -z "$key" ] || [ -z "$value" ]; then
        echo "Usage: lib_yaml_utils.value_to_env <key> <value>" >&2
        return 2
    fi
    echo "[$(date +"%Y-%m-%d %T")] Setting environment variable '$key' with value '$value'..." >&2
    # Export the key-value pair as an environment variable
    echo "${key}"="${value}"

}


##################################################################
##################################################################

lib_yaml_utils.yaml_array_to_string(){
    
    local yaml_array="$1"
    
    if [ -z "$yaml_array" ]; then
        echo "Usage: lib_yaml_utils.yaml_array_to_string <yaml_array>" >&2
        return 2
    fi

    # Convert the YAML array to a space-separated string
    local string_array
    string_array="$(echo "$yaml_array" | grep -v '^&' | sed 's/^- //' | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
    
    echo "\"${string_array}\""
}


lib_yaml_utils.join_array(){
    
    local string_array="$1"
    local order="$2"
    local separator="$3"
    
    if [ -z "$string_array" ]; then
        echo "Usage: lib_yaml_utils.join_array <string_array> [order] [separator]" >&2
        return 2
    fi

    # Convert the space-separated string to a domain-separated string
    local domain_string
    if [ -z "$separator" ]; then
        separator='.'
    fi

    order=${order:-asc}
    if [ "$order" == "desc" ]; then
        string_array=$(echo "$string_array" | tr ' ' '\n' | sort -r | tr '\n' ' ')
    else
        string_array=$(echo "$string_array" | tr ' ' '\n' | sort | tr '\n' ' ')
    fi

    domain_string="$(echo "$string_array" | sed 's/[[:space:]]*$//' | tr ' ' "$separator")"
    
    echo "${domain_string}"
}


################################################################
################################################################

lib_yaml_utils.yaml_service_array_to_string(){
    local yaml_array="$1"
    local separator="${2:-/}"

    [ -n "$yaml_array" ] || {
        echo "Usage: lib_yaml_utils.yaml_service_array_to_string <yaml_array> [separator]" >&2
        return 2
    }

    local yaml_bin
    yaml_bin=$(lib_yaml_utils.check_yaml)
    if [ -z "$yaml_bin" ] || [ "$yaml_bin" = "/dev/null" ]; then
        echo "Error: yq not found in PATH" >&2
        return 127
    fi


    local expr
    expr=$(printf '.[] | "\\(.name)%s\\(.version)"' "$separator")
    echo "\"$(echo "$yaml_array" | "$yaml_bin" eval -r "$expr" - | paste -sd' ' -)\""
}



##################################################################
##################################################################

lib_yaml_utils.setenv_app_values(){

    local yaml_file=$1
    local env_file=$2
    local root_project_path=$3

    app_project_path="$root_project_path"
    lib_yaml_utils.value_to_env "APP_PROJECT_PATH" "$app_project_path" >> "$env_file"


    lib_yaml_utils.value_to_env "APP_LONG_NAME" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.long_name" "cod-app")" >> "$env_file"
    lib_yaml_utils.value_to_env "APP_SHORT_NAME" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.short_name" "app")" >> "$env_file"
    lib_yaml_utils.value_to_env "APP_PROJECT_VERSION" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.project.version" "1.0")" >> "$env_file"
    lib_yaml_utils.value_to_env "APP_PROJECT_TAG" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.project.tag" "1.0.0")" >> "$env_file"
    # lib_yaml_utils.value_to_env "APP_PROJECT_SGBD" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.project.sgbd" "postgresql")" >> "$env_file"
    
    # yaml_array=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.project.sgbd_exclude_array" "")
    # string_array=$(lib_yaml_utils.yaml_array_to_string "$yaml_array")
    # lib_yaml_utils.value_to_env "APP_PROJECT_SGBD_EXCLUDE_ARRAY" "${string_array}" >> "$env_file"

    yaml_array=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.domain_name_array" "")
    string_array=$(lib_yaml_utils.yaml_array_to_string "$yaml_array")
    string_array_raw="${string_array//\"/}"
    order=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.domain_name_order" "asc")
    separator=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.domain_name_separator" ".")
    domain_name=$(lib_yaml_utils.join_array "${string_array_raw}" "${order}" "${separator}")
    lib_yaml_utils.value_to_env "APP_DOMAIN_NAME" "${domain_name}" >> "$env_file"
    order=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.package_name_order" "desc")
    separator=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.package_name_separator" ".")
    package_name=$(lib_yaml_utils.join_array "${string_array_raw}" "${order}" "${separator}")
    lib_yaml_utils.value_to_env "APP_PACKAGE_NAME" "${package_name}" >> "$env_file"
    order=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.package_path_order" "desc")
    separator=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.package_path_separator" "/")
    package_path=$(lib_yaml_utils.join_array "${string_array_raw}" "${order}" "${separator}")
    lib_yaml_utils.value_to_env "APP_PACKAGE_PATH" "${package_path}" >> "$env_file"

    # lib_yaml_utils.value_to_env "APP_FILES_BASE_FOLDER" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.files.base_folder" "data")" >> "$env_file"
    # yaml_array=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.files.subfolder_array" "")
    # string_array=$(lib_yaml_utils.yaml_array_to_string "$yaml_array")
    # lib_yaml_utils.value_to_env "APP_FILES_SUBFOLDER_ARRAY" "${string_array}" >> "$env_file"

    yaml_array=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.service_array" "")
    separator=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.service_name_version_separator" "/")
    string_array=$(lib_yaml_utils.yaml_service_array_to_string "$yaml_array" "$separator")
    lib_yaml_utils.value_to_env "APP_SERVICE_ARRAY" "${string_array}" >> "$env_file"


    yaml_array=$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.infra_array" "")
    string_array=$(lib_yaml_utils.yaml_array_to_string "$yaml_array")
    lib_yaml_utils.value_to_env "APP_INFRA_ARRAY" "${string_array}" >> "$env_file"

}


lib_yaml_utils.setenv_app_expanded_values(){

    local yaml_file=$1
    local env_file=$2

    app_long_name="$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.long_name" "cod-app")"
    app_short_name="$(lib_yaml_utils.get_yaml_key "$yaml_file" "app.short_name" "app")"

    app_long_name_spinal=$app_long_name
    app_short_name_spinal=$app_short_name

    app_long_name_upper=$(lib_string_utils.spinal_to_upper $app_long_name_spinal)
    app_long_name_lower=$(lib_string_utils.spinal_to_lower $app_long_name_spinal)
    app_long_name_camel=$(lib_string_utils.spinal_to_camelcase $app_long_name_spinal)
    app_short_name_upper=$(lib_string_utils.spinal_to_upper $app_short_name_spinal)
    app_short_name_lower=$(lib_string_utils.spinal_to_lower $app_short_name_spinal)
    app_short_name_camel=$(lib_string_utils.spinal_to_camelcase $app_short_name_spinal)

    lib_yaml_utils.value_to_env "APP_LONG_NAME_SPINAL" "$app_long_name_spinal" >> "$env_file"
    lib_yaml_utils.value_to_env "APP_SHORT_NAME_SPINAL" "$app_short_name_spinal" >> "$env_file"
    lib_yaml_utils.value_to_env "APP_LONG_NAME_UPPER" "$app_long_name_upper" >> "$env_file"
    lib_yaml_utils.value_to_env "APP_LONG_NAME_LOWER" "$app_long_name_lower" >> "$env_file"
    lib_yaml_utils.value_to_env "APP_LONG_NAME_CAMEL" "$app_long_name_camel" >> "$env_file"
    lib_yaml_utils.value_to_env "APP_SHORT_NAME_UPPER" "$app_short_name_upper" >> "$env_file"
    lib_yaml_utils.value_to_env "APP_SHORT_NAME_LOWER" "$app_short_name_lower" >> "$env_file"
    lib_yaml_utils.value_to_env "APP_SHORT_NAME_CAMEL" "$app_short_name_camel" >> "$env_file"


}


lib_yaml_utils.setenv_docker_values(){

    local yaml_file=$1
    local env_file=$2

    lib_yaml_utils.value_to_env "DOCKER_CUSTOM_USERNAME_ON_INSTALL" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "docker.custom_username_on_install" "changeit")" >> "$env_file"
    lib_yaml_utils.value_to_env "DOCKER_CUSTOM_USERID" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "docker.custom_userid" "1000")" >> "$env_file"
    lib_yaml_utils.value_to_env "DOCKER_FILE_MAINTAINER" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "docker.file_maintainer" "Govern de les Illes Balears <govern@ib.es>")" >> "$env_file"

}


lib_yaml_utils.setenv_data_values(){

    local yaml_file=$1
    local env_file=$2

    lib_yaml_utils.value_to_env "DATA_BASE_PATH" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "data.base_path" "../data")" >> "$env_file"
    yaml_array=$(lib_yaml_utils.get_yaml_key "$yaml_file" "data.subfolders" "")
    string_array=$(lib_yaml_utils.yaml_array_to_string "$yaml_array")
    lib_yaml_utils.value_to_env "DATA_SUBFOLDERS" "${string_array}" >> "$env_file"

}

lib_yaml_utils.setenv_ssl_values(){

    local yaml_file=$1
    local env_file=$2

    lib_yaml_utils.value_to_env "SSL_CERTS_PATH" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.certs_path" "../data/etc/ssl/certs")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_CACERTS_PATH" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.cacerts_path" "../data/etc/ssl/cacerts")" >> "$env_file"

    lib_yaml_utils.value_to_env "SSL_NAMECA" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.nameca" "ca")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_NAMECLIENT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.nameclient" "client")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_NAMESERVER" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.nameserver" "server")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_C" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.C" "ES")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_ST" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.ST" "ILLES BALEARS")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_L" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.L" "PALMA")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_O" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.O" "FUNDACIO BIT")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_OU" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.OU" "GOVERN DIGITAL")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_CN" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.CN" "CERTIFICAT DE PREPRODUCCIO DE LA FUNDACIO BIT")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_SERIAL_NUMBER" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.serialNumber" "S0711001H")" >> "$env_file"
    lib_yaml_utils.value_to_env "SSL_EMAIL_ADDRESS" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.emailAddress" "pinbal@fundaciobit.org")" >> "$env_file"
    
    lib_yaml_utils.value_to_env "SSL_ALT_NAMES_DNS" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "ssl.alt_names.DNS" "fundaciobit.org")" >> "$env_file"
    
}

lib_yaml_utils.setenv_jdk_values(){

    local yaml_file=$1
    local env_file=$2

    lib_yaml_utils.value_to_env "JDK_VERSION" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "jdk.version" "jdk-11")" >> "$env_file"
    lib_yaml_utils.value_to_env "JDK_BASE_PATH" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "jdk.base_path" ".java")" >> "$env_file"
    lib_yaml_utils.value_to_env "JDK_BASE_URL" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "jdk.base_url" "https://download.java.net/openjdk/jdk11.0.0.2/ri/")" >> "$env_file"
    lib_yaml_utils.value_to_env "JDK_LINUX_FILE" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "jdk.linux_file" "openjdk-11.0.0.2_linux-x64.tar.gz")" >> "$env_file"
    lib_yaml_utils.value_to_env "JDK_WINDOWS_FILE" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "jdk.windows_file" "openjdk-11.0.0.2_windows-x64.zip")" >> "$env_file"

}

lib_yaml_utils.setenv_maven_values(){

    local yaml_file=$1
    local env_file=$2

    lib_yaml_utils.value_to_env "MAVEN_VERSION" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "maven.version" "3.8.4")" >> "$env_file"
    lib_yaml_utils.value_to_env "MAVEN_BASE_PATH" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "maven.base_path" ".maven")" >> "$env_file"
    lib_yaml_utils.value_to_env "MAVEN_M2_PATH" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "maven.m2_path" ".m2")" >> "$env_file"
    lib_yaml_utils.value_to_env "MAVEN_BASE_URL" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "maven.base_url" "https://archive.apache.org/dist/maven/maven-3/3.8.4/binaries/")" >> "$env_file"
    lib_yaml_utils.value_to_env "MAVEN_LINUX_FILE" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "maven.linux_file" "apache-maven-3.8.4-bin.tar.gz")" >> "$env_file"
    lib_yaml_utils.value_to_env "MAVEN_WINDOWS_FILE" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "maven.windows_file" "apache-maven-3.8.4-bin.zip")" >> "$env_file"

}

lib_yaml_utils.setenv_projectebase_values(){

    local yaml_file=$1
    local env_file=$2

    lib_yaml_utils.value_to_env "PROJECTEBASE_ARCHETYPE_VERSION" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.archetype_version" "1.0.15")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_BACK" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.back" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_FRONT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.front" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_API_INTERNA" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.api_interna" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_API_EXTERNA" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.api_externa" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_API_FIRMA_SIMPLE" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.api_firma_simple" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_ARXIU" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.arxiu" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_REGISTRE" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.registre" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_NOTIB" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.notib" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_DIR3_CAIB" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.dir3_caib" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_DISTRIBUCIO" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.distribucio" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_PINBAL" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.pinbal" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_SISTRA2" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.sistra2" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_WS" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.ws" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "PROJECTEBASE_PERFIL_BAT_SH" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "projectebase.perfil.bat_sh" "true")" >> "$env_file"

}

lib_yaml_utils.setenv_portainer_values(){
    
    local yaml_file=$1
    local env_file=$2

    lib_yaml_utils.value_to_env "PORTAINER_DEFAULT_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "portainer.default_port" "9443")" >> "$env_file"
    lib_yaml_utils.value_to_env "PORTAINER_LEGACY_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "portainer.legacy_port" "9000")" >> "$env_file"
    lib_yaml_utils.value_to_env "PORTAINER_HTTP_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "portainer.http_port" "9000")" >> "$env_file"
    lib_yaml_utils.value_to_env "PORTAINER_HTTPS_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "portainer.https_port" "9443")" >> "$env_file"

}


lib_yaml_utils.setenv_pgadmin_values(){
    
    local yaml_file=$1
    local env_file=$2

    lib_yaml_utils.value_to_env "PGADMIN_DEFAULT_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "pgadmin.default_port" "80")" >> "$env_file"
    lib_yaml_utils.value_to_env "PGADMIN_HTTP_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "pgadmin.http_port" "5540")" >> "$env_file"
}



lib_yaml_utils.setenv_nginx_values(){

    local yaml_file=$1
    local env_file=$2

    lib_yaml_utils.value_to_env "NGINX_DOMAIN_NAME" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "nginx.domain_name" "local")" >> "$env_file"
    lib_yaml_utils.value_to_env "NGINX_SERVER_NAME" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "nginx.server_name" "__app_long_name__")" >> "$env_file"
    lib_yaml_utils.value_to_env "NGINX_SERVER_PROTOCOL" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "nginx.server_protocol" "https")" >> "$env_file"
    

    lib_yaml_utils.value_to_env "NGINX_DEFAULT_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "nginx.default_port" "80")" >> "$env_file"
    lib_yaml_utils.value_to_env "NGINX_HTTP_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "nginx.http_port" "80")" >> "$env_file"
    lib_yaml_utils.value_to_env "NGINX_HTTPS_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "nginx.https_port" "443")" >> "$env_file"
    lib_yaml_utils.value_to_env "NGINX_DEFAULT_CONF_FILE" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "nginx.default_conf_file" "default.conf")" >> "$env_file"

    nginx_host_ip=$(hostname -I | awk '{print $1}')
    lib_yaml_utils.value_to_env "NGINX_HOST_IP" "$nginx_host_ip" >> "$env_file"
}

lib_yaml_utils.setenv_keycloak_values(){

    local yaml_file=$1
    local env_file=$2

    lib_yaml_utils.value_to_env "KEYCLOAK_DEFAULT_CONF_FILE" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.default_conf_file" "import-goib-realm.json")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_ADMIN_USERNAME" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.admin_username" "admin")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_HEALTH_ENABLED" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.health_enabled" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_METRICS_ENABLED" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.metrics_enabled" "true")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_PROXY_HEADERS" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.proxy_headers" "xforwarded")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_SERVER_DOMAIN" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.server_domain" "local")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_SERVER_NAME" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.server_name" "__app_long_name__")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_SERVER_PROTOCOL" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.server_protocol" "https")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_HOSTNAME" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.hostname" "__app_long_name__")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_HTTP_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.http_port" "8080")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_HTTPS_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.https_port" "8443")" >> "$env_file"

    lib_yaml_utils.value_to_env "KEYCLOAK_DB" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.db.vendor" "postgres")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_DB_HOSTNAME" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.db.hostname" "db.__app_long_name__.fundaciobit.org")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_DB_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.db.port" "5541")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_DB_URL_HOST" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.db.url_host" "db.__app_long_name__.fundaciobit.org")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_DB_URL_PORT" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.db.url_port" "5432")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_DB_URL_DATABASE" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.db.url_database" "keycloak")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_DB_URL_SCHEMA" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.db.url_schema" "keycloak")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_DB_USERNAME" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.db.username" "keycloak")" >> "$env_file"

    lib_yaml_utils.value_to_env "KEYCLOAK_LOG_LEVEL" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.log_level" "INFO")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_LOG_CONSOLE_LEVEL" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.log_console_level" "DEBUG")" >> "$env_file"
    lib_yaml_utils.value_to_env "KEYCLOAK_LOG_FILE_LEVEL" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "keycloak.log_file_level" "DEBUG")" >> "$env_file"




    keycloak_host_ip=$(hostname -I | awk '{print $1}')
    lib_yaml_utils.value_to_env "KEYCLOAK_HOST_IP" "$keycloak_host_ip" >> "$env_file"

}



##################################################################################################################################
##################################################################################################################################


# lib_yaml_utils.setenv_python_values(){

#     local yaml_file=$1
#     local env_file=$2

#     lib_yaml_utils.value_to_env "PYTHON_PATH" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "python.path" "/usr/bin")" >> "$env_file"

# }


# lib_yaml_utils.setenv_python_app_values(){

#     local yaml_file=$1
#     local env_file=$2

#     lib_yaml_utils.value_to_env "PYTHON_APP_VENV" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "python-app.venv" "venv-scripts")" >> "$env_file"
#     lib_yaml_utils.value_to_env "PYTHON_APP_VERSION" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "python-app.version" "3.11")" >> "$env_file"
#     python_target_name=$(lib_yaml_utils.get_yaml_key "$yaml_file" "python-app.target_name" "local")
#     lib_yaml_utils.value_to_env "PYTHON_APP_TARGET_NAME" "$python_target_name" >> "$env_file"

#     base_path_key="python.target.${python_target_name}.base_path"
#     lib_yaml_utils.value_to_env "PYTHON_APP_BASE_PATH" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "${base_path_key}" "./")" >> "$env_file"
#     venv_prefix_key="python.target.${python_target_name}.venv-prefix"
#     lib_yaml_utils.value_to_env "PYTHON_APP_VENV_PREFIX" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "${venv_prefix_key}" "./")" >> "$env_file"
#     lib_yaml_utils.value_to_env "PYTHON_APP_ENABLED" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "python-app.enabled" "true")" >> "$env_file"
# }


# lib_yaml_utils.setenv_python_scripts_values(){

#     local yaml_file=$1
#     local env_file=$2

    
#     lib_yaml_utils.value_to_env "PYTHON_SCRIPTS_VENV" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "python-scripts.venv" "venv-scripts")" >> "$env_file"
#     lib_yaml_utils.value_to_env "PYTHON_SCRIPTS_VERSION" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "python-scripts.version" "3.11")" >> "$env_file"
#     python_target_name=$(lib_yaml_utils.get_yaml_key "$yaml_file" "python-scripts.target_name" "local")
#     lib_yaml_utils.value_to_env "PYTHON_SCRIPTS_TARGET_NAME" "$python_target_name" >> "$env_file"

#     base_path_key="python.target.${python_target_name}.base_path"
#     lib_yaml_utils.value_to_env "PYTHON_SCRIPTS_BASE_PATH" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "${base_path_key}" "./")" >> "$env_file"
#     venv_prefix_key="python.target.${python_target_name}.venv-prefix"
#     lib_yaml_utils.value_to_env "PYTHON_SCRIPTS_VENV_PREFIX" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "${venv_prefix_key}" "./")" >> "$env_file"
#     lib_yaml_utils.value_to_env "PYTHON_SCRIPTS_ENABLED" "$(lib_yaml_utils.get_yaml_key "$yaml_file" "python-scripts.enabled" "false")" >> "$env_file"    
# }


##################################################################
##################################################################

lib_yaml_utils.yaml_to_env(){
    
    echo ""
    echo "[$(date +"%Y-%m-%d %T")] Creating .env from settings.yaml..."
    echo ""
    
    local yaml_file=$1
    local env_file=$2
    local root_project_path=$3

    if [ -f "$yaml_file" ]; then
        echo "Found $yaml_file"

        lib_yaml_utils.setenv_app_values "$yaml_file" "$env_file" "$root_project_path"
        lib_yaml_utils.setenv_app_expanded_values "$yaml_file" "$env_file"
        lib_yaml_utils.setenv_docker_values "$yaml_file" "$env_file"
        lib_yaml_utils.setenv_data_values "$yaml_file" "$env_file"
        lib_yaml_utils.setenv_ssl_values "$yaml_file" "$env_file"
        lib_yaml_utils.setenv_jdk_values "$yaml_file" "$env_file"
        lib_yaml_utils.setenv_maven_values "$yaml_file" "$env_file"
        lib_yaml_utils.setenv_projectebase_values "$yaml_file" "$env_file"
        lib_yaml_utils.setenv_portainer_values "$yaml_file" "$env_file"
        lib_yaml_utils.setenv_pgadmin_values "$yaml_file" "$env_file"
        lib_yaml_utils.setenv_nginx_values "$yaml_file" "$env_file"
        lib_yaml_utils.setenv_keycloak_values "$yaml_file" "$env_file"
        # lib_yaml_utils.setenv_python_values "$yaml_file" "$env_file"
        # lib_yaml_utils.setenv_python_scripts_values "$yaml_file" "$env_file"
        # lib_yaml_utils.setenv_python_app_values "$yaml_file" "$env_file"
    
    else
        echo "Error: YAML file not found: $yaml_file"
    fi

    echo "[$(date +"%Y-%m-%d %T")] Transformed $yaml_file to .env..."

}

##################################################################
##################################################################

lib_yaml_utils.setenv(){
   
    local root_project_path=$1

    if [[ $(lib_yaml_utils.check_yaml) != "/dev/null" ]]; then
        touch .environment
        for FILE in settings.yaml; do
            if [[ ${FILE} == *.backup ]]
            then
                echo "Skiping backup file: "$FILE
            else
                echo "Loading: "$FILE
                echo $'\n' >> .environment
                lib_yaml_utils.yaml_to_env $FILE .environment ${root_project_path}
            fi
        done
        mv .environment .env
        echo ""
    else
        echo "Error: yq is not installed. Please install yq to proceed."
        echo "You can install yq by following the instructions at https://github.com/mikefarah/yq#install"
    fi

}



##################################################################
##################################################################



lib_yaml_utils.loadenv(){

    echo ""
    echo "[$(date +"%Y-%m-%d %T")] Loading env..."
    echo ""

    while read line; do 
        # Define the string value
        # Set space as the delimiter
        IFS='='
        #Read the split words into an array based on space delimiter
        read -a strarr <<< "$line"
        #Count the total words
        #echo "There are ${#strarr[*]} words in the text."
        key="${strarr[0]}"
        value="${strarr[1]}"
        export $key=$(eval echo $value)
        echo "$key : $(eval echo \${$key})" 
    done < <(cat $1/.env | grep -v "#" | grep -v "^$")

}

##################################################################
##################################################################

lib_yaml_utils.loaded(){
    echo lib_yaml_utils.sh loaded
    echo lib_string_utils.sh may be required
}

