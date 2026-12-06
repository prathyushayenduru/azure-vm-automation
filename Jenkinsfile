
pipeline {
    agent { label 'Linux' }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Verify Tools') {
            steps {
                sh '''
                    az version
                    python3 --version
                    git --version
                '''
            }
        }

        stage('Azure Authentication') {
            steps {
                withCredentials([
                    string(credentialsId: 'azure-client-id', variable: 'AZURE_CLIENT_ID'),
                    string(credentialsId: 'azure-client-secret', variable: 'AZURE_CLIENT_SECRET'),
                    string(credentialsId: 'azure-tenant-id', variable: 'AZURE_TENANT_ID'),
                    string(credentialsId: 'azure-subscription-id', variable: 'AZURE_SUBSCRIPTION_ID')
                ]) {
                    sh '''
                        set +x
                        az login --service-principal \
                          --username "$AZURE_CLIENT_ID" \
                          --password "$AZURE_CLIENT_SECRET" \
                          --tenant "$AZURE_TENANT_ID" \
                          --output none

                        az account set --subscription "$AZURE_SUBSCRIPTION_ID"
                        az account show --query name -o tsv
                    '''
                }
            }
        }

        stage('Create VM, Notify and Deallocate') {
            steps {
                withCredentials([
                    string(credentialsId: 'ssh-public-key', variable: 'SSH_PUBLIC_KEY'),
                    usernamePassword(
                        credentialsId: 'smtp-user',
                        usernameVariable: 'SMTP_USER',
                        passwordVariable: 'SMTP_PASS'
                    ),
                    string(credentialsId: 'mail-to', variable: 'MAIL_TO')
                ]) {
                    sh '''
                        set +x
                        export SMTP_SERVER="smtp.gmail.com"
                        export SMTP_PORT="465"

                        chmod +x create-vm.sh
                        ./create-vm.sh
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'VM created, notifications sent and VM deallocated.'
        }
        failure {
            echo 'Pipeline failed. Please check Console Output.'
        }
        always {
            sh 'az logout || true'
        }
    }
}

