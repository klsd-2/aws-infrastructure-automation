pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    parameters {
        booleanParam(
            name: 'APPLY',
            defaultValue: false,
            description: 'Apply infrastructure changes after reviewing the plan output.'
        )
    }

    environment {
        TF_IN_AUTOMATION = 'true'
        TF_INPUT = 'false'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Tool Versions') {
            steps {
                sh 'terraform version'
                sh 'aws --version'
            }
        }

        stage('Terraform Format and Init') {
            steps {
                dir('terraform') {
                    sh 'terraform fmt -check -recursive'
                    sh 'terraform init'
                }
            }
        }

        stage('Validate') {
            steps {
                dir('terraform') {
                    sh 'terraform validate'
                }
            }
        }

        stage('Plan') {
            steps {
                dir('terraform') {
                    sh 'terraform plan -out=tfplan'
                }
            }
        }

        stage('Approval') {
            when {
                expression { return params.APPLY }
            }
            steps {
                input message: 'Review the Terraform plan in the build log. Proceed with apply?', ok: 'Apply'
            }
        }

        stage('Apply') {
            when {
                expression { return params.APPLY }
            }
            steps {
                dir('terraform') {
                    sh 'terraform apply -auto-approve tfplan'
                }
            }
        }

        stage('Outputs') {
            when {
                expression { return params.APPLY }
            }
            steps {
                dir('terraform') {
                    sh 'terraform output'
                }
            }
        }
    }

    post {
        always {
            echo 'Pipeline finished. Review the console output and Terraform state handling.'
        }
    }
}
