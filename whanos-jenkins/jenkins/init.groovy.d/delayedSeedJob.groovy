import jenkins.model.Jenkins

println "[INFO] Waiting for Jenkins to finish startup before triggering seed job..."

Thread.start {
    while (Jenkins.getInstanceOrNull() == null) {
        println "[INFO] Jenkins not initialized yet..."
        sleep(5000)
    }

    println "[INFO] Jenkins instance is ready, triggering seed job..."
    def job = Jenkins.getInstanceOrNull()?.getItem("seedJob")
    if (job != null) {
        job.scheduleBuild2(0)
        println "[INFO] Seed job triggered successfully!"
    } else {
        println "[WARN] Seed job not found!"
    }
}
