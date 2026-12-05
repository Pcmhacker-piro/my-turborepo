pipeline {
  agent any

  environment {
    IMAGE = "sparksoul/my-turborepo-app"
    DOCKERHUB = credentials('dockerhub-creds')
    DATABASE_URL = credentials('database-url')
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
      }
    }

    stage('Build Image') {
      steps {
        sh '''
          docker build --target web \
            --build-arg DATABASE_URL="$DATABASE_URL" \
            -t $IMAGE:web-$BUILD_NUMBER \
            -t $IMAGE:web .
        '''
      }
    }

    stage('Push to Docker Hub') {
      steps {
        sh '''
          echo "$DOCKERHUB_PSW" | docker login -u "$DOCKERHUB_USR" --password-stdin
          docker push $IMAGE:web-$BUILD_NUMBER
          docker push $IMAGE:web
        '''
      }
    }

    stage('Deploy') {
      steps {
        sh '''
          docker rm -f my-web || true
          docker run -d \
            --name my-web \
            --restart unless-stopped \
            -p 3000:3000 \
            -e DATABASE_URL="$DATABASE_URL" \
            $IMAGE:web
        '''
      }
    }
  }

  post {
    always {
      sh 'docker logout || true'
    }
  }
}
