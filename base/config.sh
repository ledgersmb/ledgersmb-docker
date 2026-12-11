#!/bin/bash

set -e

cd /srv/ledgersmb
[[ -d ./local/conf/ ]] || mkdir ./local/conf/
if [[ -n "$SSMTP_ROOT" ]]; then
    echo "\$SSMTP_ROOT set; parameter is deprecated and will be ignored"
    LSMB_HAVE_DEPRECATED=1
fi
if [[ -n "$SSMTP_FROMLINE_OVERRIDE" ]]; then
    echo "\$SSMTP_FROMLINE_OVERRIDE set; parameter is deprecated and will be ignored"
    LSMB_HAVE_DEPRECATED=1
fi
if [[ -n "$SSMTP_MAILHUB" ]]; then
    echo "\$SSMTP_MAILHUB set; parameter is deprecated"
    if [[ -z "$LSMB_MAIL_SMTPHOST" ]]; then
        echo "  Deriving \$LSMB_MAIL_SMTPHOST setting from \$SSMTP_MAILHUB"
        LSMB_MAIL_SMTPHOST=${SSMTP_MAILHUB%:*}
    fi
    if [[ -z "$LSMB_MAIL_SMTPPORT" ]]; then
        echo "  Deriving \$LSMB_MAIL_SMTPPORT setting from \$SSMTP_MAILHUB"
        LSMB_MAIL_SMTPPORT=${SSMTP_MAILHUB#*:}
    fi
    LSMB_HAVE_DEPRECATED=1
fi
if [[ -n "$SSMTP_HOSTNAME" ]]; then
    echo "\$SSMTP_HOSTNAME set; parameter is deprecated"
    if [[ -z "$LSMB_MAIL_SMTPSENDER_HOSTNAME" ]]; then
        echo "  Deriving \$LSMB_MAIL_SMTPSENDER_HOSTNAME setting from \$SSMTP_HOSTNAME"
        LSMB_MAIL_SMTPSENDER_HOSTNAME=$SSMTP_HOSTNAME
    fi
    LSMB_HAVE_DEPRECATED=1
fi
if [[ -n "$SSMTP_USE_STARTTLS" ]]; then
    echo "\$SSMTP_USE_STARTTLS set; parameter is deprecated"
    if [[ -z "$LSMB_MAIL_SMTPTLS" ]]; then
        echo "  Deriving \$LSMB_MAIL_SMTPTLS setting from \$SSMTP_USE_STARTTLS"
        LSMB_MAIL_SMTPTLS=$SSMTP_USE_STARTTLS
    fi
    LSMB_HAVE_DEPRECATED=1
fi
if [[ -n "$SSMTP_AUTH_USER" ]]; then
    echo "\$SSMTP_AUTH_USER set; parameter is deprecated"
    if [[ -z "$LSMB_MAIL_SMTPUSER" ]]; then
        echo "  Deriving \$LSMB_MAIL_SMTPUSER setting from \$SSMTP_AUTH_USER"
        LSMB_MAIL_SMTPUSER=$SSMTP_AUTH_USER
    fi
    LSMB_HAVE_DEPRECATED=1
fi
if [[ -n "$SSMTP_AUTH_PASS" ]]; then
    echo "\$SSMTP_AUTH_PASS set; parameter is deprecated"
    if [[ -z "$LSMB_MAIL_SMTPPASS" ]]; then
        echo "  Deriving \$LSMB_MAIL_SMTPPASS setting from \$SSMTP_AUTH_PASS"
        LSMB_MAIL_SMTPPASS=$SSMTP_AUTH_PASS
    fi
    LSMB_HAVE_DEPRECATED=1
fi
if [[ -n "$SSMTP_AUTH_METHOD" ]]; then
    echo "\$SSMTP_AUTH_METHOD set; parameter is deprecated"
    if [[ -z "$LSMB_MAIL_SMTPAUTHMECH" ]]; then
        echo "  Deriving \$LSMB_MAIL_SMTPAUTHMECH setting from \$SSMTP_AUTH_METHOD"
        LSMB_MAIL_SMTPAUTHMECH=$SSMTP_AUTH_METHOD
    fi
    LSMB_HAVE_DEPRECATED=1
fi

if [[ -n "$LSMB_HAVE_DEPRECATED" ]]; then
    echo "!!! DEPRECATED \$SSMTP_* PARAMETERS WILL BE REMOVED in the 1.9 image!!!"
fi

if [[ ! -f ./local/conf/ledgersmb.yaml ]]; then
  if [[ "x$LSMB_MAIL_SMTPTLS" == "xyes" ]]; then
     tls_mode=starttls
  elif [[ "x$LSMB_MAIL_SMTPTLS" == "xraw" ]]; then
     tls_mode=ssl
  else
     tls_mode=none
  fi
  cat <<EOF >./local/conf/ledgersmb.yaml
cookie:
  name: LedgerSMB

default_locale:
  \$class: LedgerSMB::LanguageResolver
  directory:
    \$ref: paths/locale

db:
  \$class: LedgerSMB::Database::Factory
  connect_data:
    host: ${POSTGRES_HOST:-postgres}
    port: ${POSTGRES_PORT:-5432}
    sslmode: ${POSTGRES_SSLMODE:-prefer}
  data_dir:
    \$ref: paths/sql_data
  source_dir:
    \$ref: paths/sql

environment_variables:
  \$class: LedgerSMB::EnvVarSetter
  lifecycle: eager
  method: set
  args:
    PATH: /bin:/usr/bin:/usr/local/bin:/usr/local/pgsql/bin

extra_middleware: []

logging:
  level: ${LSMB_LOG_LEVEL:-INFO}

login_settings:
  default_db: ${LSMB_DEFAULT_DB:-ledgersmb}

mail:
  transport:
    \$class: Email::Sender::Transport::SMTP
    ssl: $tls_mode

miscellaneous:
  backup_email_from: ${LSMB_BACKUP_EMAIL_FROM:-ledgersmb-backup@localhost}
  max_upload_size: ${LSMB_MAX_UPLOAD_SIZE:-10485760}
  proxy_ip: ${PROXY_IP:-172.17.0.1/12}

output_formatter:
  \$class: LedgerSMB::Template::Formatter
  plugins:
    # PDF output based on LaTeX input
    - \$class: LedgerSMB::Template::Plugin::LaTeX
      format: PDF
    # PostScript output based on LaTeX input
    - \$class: LedgerSMB::Template::Plugin::LaTeX
      format: PS
    # Excel (XLS) output
    - \$class: LedgerSMB::Template::Plugin::XLSX
      format: XLS
    # Excel (XLSX) output
    - \$class: LedgerSMB::Template::Plugin::XLSX
      format: XLSX
    # etc...
    - \$class: LedgerSMB::Template::Plugin::ODS
    - \$class: LedgerSMB::Template::Plugin::CSV
      numberformat: "1000.00"
    - \$class: LedgerSMB::Template::Plugin::CSV
      format: "CSV/User number format"
    - \$class: LedgerSMB::Template::Plugin::TXT
    - \$class: LedgerSMB::Template::Plugin::HTML
    # Custom external tool
    - \$class: LedgerSMB::Template::Plugin::External
      command: /bin/true %d %f %o
      format: bin
      formats:
      - bin
      - binx
      input_extension: bin
      mime_type: application/binary

paths:
  \$class: Beam::Wire
  config:
    locale: ./locale/po/
    sql: ./sql/
    sql_data: ./locale/
    templates: ./templates/
    UI: ./UI/
    UI_cache: lsmb_templates/
    workflows:
    - ./workflows
    - ./custom_workflows

reconciliation_importer:
  \$class: LedgerSMB::Reconciliation::Parser
  # Creates actual input parsers mapping to the standard internal representation
  configurations:
  - \$class: LedgerSMB::Reconciliation::Parser::OFX
    name: OFX Bank statement
  - \$class: LedgerSMB::Reconciliation::Parser::CAMT053
    name: ISO 20022 - CAMT.053 (Customer statement)
  - \$class: LedgerSMB::Reconciliation::Parser::CSV
    name: PayPal (CSV / Column names)
    first_row: headers
    mapping:
      source:
        column: Transaction ID
      amount:
        column: Gross
        format: 1'000.00
      type:
        column: Type
      date:
        column: Date
        format: DD/MM/YYYY
  - \$class: LedgerSMB::Reconciliation::Parser::CSV
    name: PayPal (CSV / Column numbers -- no headings)
    first_row: data
    mapping:
      source:
        column: 13
      amount:
        column: 8
        format: 1'000.00
      type:
        column: 5
      date:
        column: 1
        format: DD/MM/YYYY

ui:
  \$class: LedgerSMB::Template::UI
  \$method: new_UI
  \$lifecycle: eager
  cache:
    \$ref: paths/UI_cache
  root:
    \$ref: paths/UI

workflows:
  \$class: LedgerSMB::Workflow::Loader
  \$lifecycle: eager
  \$method: load
  directories:
    \$ref: paths/workflows
  lifecycle: eager
EOF

  if [[ -n "$LSMB_MAIL_SMTPHOST" ]]
  then
      if [[ "$LSMB_MAIL_SMTPHOST" == "__CONTAINER_GATEWAY__" ]]
      then
         LSMB_MAIL_SMTPHOST="$(ip route | awk '/default/ { print $3 }')"
         export LSMB_MAIL_SMTPHOST
      fi

      cat <<EOF >./local/conf/ledgersmb.000.yaml
mail:
  transport:
    host: $LSMB_MAIL_SMTPHOST
EOF
  fi

  if [[ -n "$LSMB_MAIL_SMTPPORT" ]]
  then
      cat <<EOF >./local/conf/ledgersmb.001.yaml
mail:
  transport:
    port: $LSMB_MAIL_SMTPPORT
EOF
  fi

  if [[ -n "$LSMB_MAIL_SMTPSENDER_HOSTNAME" ]]
  then
      cat <<EOF >./local/conf/ledgersmb.002.yaml
mail:
  transport:
    helo: $LSMB_MAIL_SMTPSENDER_HOSTNAME
EOF
  fi

  if [[ -n "$LSMB_MAIL_SMTPUSER" ]]
  then
      cat <<EOF >./local/conf/ledgersmb.003.yaml
mail:
  transport:
    sasl_authenticator:
      \$class: Authen::SASL
      mechanism: $LSMB_MAIL_SMTPAUTHMECH
      callback:
        user: $LSMB_MAIL_SMTPUSER
        pass: $LSMB_MAIL_SMTPPASS
EOF
  fi
fi

exit 0
