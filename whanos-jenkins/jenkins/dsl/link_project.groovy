folder('Projects')

job('link-project') {
    description('Links a new repository into the Whanos system (HTTPS or SSH)')

    parameters {
        stringParam('REPO_URL', '', 'Git repository URL (HTTPS or SSH)')
        stringParam('BRANCH', 'main', 'Branch to monitor')
    }

    steps {
        shell('''
            REPO_URL="${REPO_URL}"
            BRANCH="${BRANCH}"
            
            if echo "$REPO_URL" | grep -q "^git@"; then
                REPO_NAME=$(echo "$REPO_URL" | awk -F'[/:]' '{print $NF}' | awk -F'.git' '{print $1}')
                IS_SSH="true"
            else
                REPO_NAME=$(basename "$REPO_URL" .git)
                IS_SSH="false"
            fi

            DSL_FILE="${WORKSPACE}/generated_job_dsl.groovy"

            # Générer le DSL en fonction du type de repo (SSH ou HTTPS)
            if [ "$IS_SSH" = "true" ]; then
                cat > "$DSL_FILE" <<EOFDSL
folder("Projects")

job("Projects/${REPO_NAME}") {
    description("Auto-generated Whanos job for ${REPO_URL}")
    scm {
        git {
            remote {
                url("${REPO_URL}")
                credentials('git-ssh-credentials-id')
            }
            branch("${BRANCH}")
            extensions {
                cloneOptions {
                    shallow(false)
                }
            }
        }
    }

    triggers {
        scm('H/5 * * * *')
    }

    wrappers {
        credentialsBinding {
            usernamePassword("ACR_USER", "ACR_PASS", "acr-credentials")
            string("AZURE_CLIENT_ID", "azure-client-id")
            string("AZURE_CLIENT_SECRET", "azure-client-secret")
            string("AZURE_TENANT_ID", "azure-tenant-id")
            string("AZURE_SUBSCRIPTION_ID", "azure-subscription-id")
        }
    }

    steps {
        shell('bash /var/jenkins_home/scripts/cube.sh')
    }
}
EOFDSL
            else
                cat > "$DSL_FILE" <<EOFDSL
folder("Projects")

job("Projects/${REPO_NAME}") {
    description("Auto-generated Whanos job for ${REPO_URL}")
    scm {
        git {
            remote {
                url("${REPO_URL}")
                credentials('git-credentials-id')
            }
            branch("${BRANCH}")
            extensions {
                cloneOptions {
                    shallow(false)
                }
            }
        }
    }

    triggers {
        scm('H/5 * * * *')
    }

    wrappers {
        credentialsBinding {
            usernamePassword("ACR_USER", "ACR_PASS", "acr-credentials")
            string("AZURE_CLIENT_ID", "azure-client-id")
            string("AZURE_CLIENT_SECRET", "azure-client-secret")
            string("AZURE_TENANT_ID", "azure-tenant-id")
            string("AZURE_SUBSCRIPTION_ID", "azure-subscription-id")
        }
    }

    steps {
        shell('bash /var/jenkins_home/scripts/cube.sh')
    }
}
EOFDSL
            fi

            echo "✅ DSL file created at $DSL_FILE"
        ''')

        dsl {
            external('generated_job_dsl.groovy')
        }
    }
}
