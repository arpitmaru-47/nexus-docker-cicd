
pipeline {
    agent any

    options {
        timeout(time: 25, unit: 'MINUTES')
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    environment {
        IMAGE_NAME = 'nexus-docker-cicd'
        DEPLOY_CONTAINER = 'nexus-docker-cicd-app'
        DEPLOY_PORT = '18080'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm

                script {
                    env.GIT_SHA = sh(
                        script: 'git rev-parse --short=12 HEAD',
                        returnStdout: true
                    ).trim()

                    env.BUILD_IMAGE =
                        "${env.IMAGE_NAME}:${env.BUILD_NUMBER}"

                    env.COMMIT_IMAGE =
                        "${env.IMAGE_NAME}:${env.GIT_SHA}"
                }

                echo "Git SHA: ${env.GIT_SHA}"
            }
        }

        stage('Validate Environment') {
            steps {
                sh '''
                    set -eu
                    docker --version
                    docker info >/dev/null

                    test -f Dockerfile
                    test -f package.json
                    test -f src/index.html
                    test -f test/app.test.js

                    echo "Docker environment verified"
                '''
            }
        }

        stage('Automated Tests') {
            steps {
                sh '''
                    docker build \
                      --target test \
                      -t nexus-docker-test:${BUILD_NUMBER} .
                '''
            }
        }

        stage('Production Image Build') {
            steps {
                sh '''
                    docker build \
                      --pull \
                      --target production \
                      -t ${BUILD_IMAGE} \
                      -t ${COMMIT_IMAGE} .
                '''
            }
        }

        stage('Image Verification') {
            steps {
                sh '''
                    docker image inspect ${BUILD_IMAGE}
                    docker image inspect ${COMMIT_IMAGE}
                '''
            }
        }

        stage('Container Smoke Test') {
            steps {
                sh '''
                    set -eu

                    SMOKE_NAME="nexus-smoke-${BUILD_NUMBER}"

                    cleanup() {
                        docker rm -f "$SMOKE_NAME" >/dev/null 2>&1 || true
                    }

                    trap cleanup EXIT

                    docker run -d \
                      --name "$SMOKE_NAME" \
                      -p 18083:80 \
                      "$BUILD_IMAGE"

                    HEALTHY=0

                    for i in $(seq 1 15); do
                        if docker exec "$SMOKE_NAME" \
                            wget -qO- http://127.0.0.1/ \
                            | grep -q "NEXUS Docker CI/CD"; then

                            HEALTHY=1
                            break
                        fi

                        sleep 2
                    done

                    if [ "$HEALTHY" -ne 1 ]; then
                        docker logs "$SMOKE_NAME"
                        exit 1
                    fi

                    echo "Container smoke test successful"
                '''
            }
        }

        stage('Local Deployment') {
            when {
                allOf {
                    branch 'main'
                    not {
                        changeRequest()
                    }
                }
            }

            steps {
                sh '''
                    set -eu

                    PREVIOUS_IMAGE=""

                    if docker inspect "$DEPLOY_CONTAINER" >/dev/null 2>&1; then

                        PREVIOUS_IMAGE=$(docker inspect \
                          --format='{{.Config.Image}}' \
                          "$DEPLOY_CONTAINER")

                        echo "Previous image: $PREVIOUS_IMAGE"

                        docker rm -f "$DEPLOY_CONTAINER"
                    fi

                    if ! docker run -d \
                        --name "$DEPLOY_CONTAINER" \
                        --restart unless-stopped \
                        -p "${DEPLOY_PORT}:80" \
                        "$BUILD_IMAGE"; then

                        if [ -n "$PREVIOUS_IMAGE" ]; then
                            docker run -d \
                              --name "$DEPLOY_CONTAINER" \
                              --restart unless-stopped \
                              -p "${DEPLOY_PORT}:80" \
                              "$PREVIOUS_IMAGE"
                        fi

                        exit 1
                    fi

                    HEALTHY=0

                    for i in $(seq 1 15); do

                        if docker exec "$DEPLOY_CONTAINER" \
                            wget -qO- http://127.0.0.1/ \
                            | grep -q "NEXUS Docker CI/CD"; then

                            HEALTHY=1
                            break
                        fi

                        sleep 2
                    done

                    if [ "$HEALTHY" -ne 1 ]; then

                        docker logs "$DEPLOY_CONTAINER"
                        docker rm -f "$DEPLOY_CONTAINER" || true

                        if [ -n "$PREVIOUS_IMAGE" ]; then

                            echo "Restoring previous image"

                            docker run -d \
                              --name "$DEPLOY_CONTAINER" \
                              --restart unless-stopped \
                              -p "${DEPLOY_PORT}:80" \
                              "$PREVIOUS_IMAGE"
                        fi

                        exit 1
                    fi

                    echo "Deployment healthy"
                '''
            }
        }
    }

    post {
        success {
            echo 'NEXUS DOCKER CI/CD SUCCESS'
        }

        failure {
            echo 'NEXUS DOCKER CI/CD FAILED'
        }

        always {
            echo "Build: ${env.BUILD_NUMBER}"
            echo "Commit: ${env.GIT_SHA ?: 'Unavailable'}"
            echo "Result: ${currentBuild.currentResult}"
        }
    }
}
