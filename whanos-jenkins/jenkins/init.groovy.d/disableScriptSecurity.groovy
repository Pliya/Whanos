import jenkins.model.Jenkins
import javaposse.jobdsl.plugin.GlobalJobDslSecurityConfiguration

Thread.start {
    println "[INFO] Waiting for Job DSL plugin to load..."
    while (Jenkins.getInstanceOrNull()?.getPlugin("job-dsl") == null) {
        println "[INFO] Job DSL plugin not yet ready..."
        sleep(5000)
    }

    println "[INFO] Job DSL plugin detected, disabling script security..."
    def config = Jenkins.getInstanceOrNull()
        .getExtensionList(javaposse.jobdsl.plugin.GlobalJobDslSecurityConfiguration.class)[0]

    if (config != null) {
        config.useScriptSecurity = false
        config.save()
        println "[INFO] Job DSL script security disabled successfully!"
    } else {
        println "[WARN] Unable to find GlobalJobDslSecurityConfiguration extension!"
    }
}
