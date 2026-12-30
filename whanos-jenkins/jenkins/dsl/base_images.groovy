folder('Whanos base images') {
    description('Base image build jobs for all supported languages')
}

def languages = ['c', 'java', 'javascript', 'python', 'befunge']

languages.each { lang ->
    job("Whanos base images/whanos-${lang}") {
        description("Builds Whanos base image for ${lang}")
        scm {
            git('https://github.com/your-org/whanos-images.git', 'main')
        }
        steps {
            shell("docker build -t whanos-${lang} -f images/${lang}/Dockerfile.base .")
        }
    }
}

job('Whanos base images/Build all base images') {
    steps {
        downstreamParameterized {
            languages.each { lang ->
                trigger("Whanos base images/whanos-${lang}") {}
            }
        }
    }
}
