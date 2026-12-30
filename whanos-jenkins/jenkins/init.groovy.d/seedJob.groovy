import jenkins.model.*
import hudson.model.FreeStyleProject
import javaposse.jobdsl.plugin.ExecuteDslScripts

println "Creating seed job for Whanos"

def instance = Jenkins.getInstance()

def jobName = "Seed Job"
def job = instance.getItemByFullName(jobName)

if (job == null) {
    println "Creating seed job..."
    def seedJob = instance.createProject(FreeStyleProject.class, jobName)
    seedJob.setDescription("Bootstraps all Whanos jobs using Job DSL scripts")
    seedJob.setCustomWorkspace("/var/jenkins_home")
    def dslBuilder = new ExecuteDslScripts()
    dslBuilder.setTargets("dsl/**/*.groovy")
    dslBuilder.setUseScriptText(false)
    try {
        def rja = Class.forName('javaposse.jobdsl.plugin.ExecuteDslScripts$RemovedJobAction')
            .enumConstants.find { it.name() == 'DELETE' }
        def rva = Class.forName('javaposse.jobdsl.plugin.ExecuteDslScripts$RemovedViewAction')
            .enumConstants.find { it.name() == 'DELETE' }
        def ls  = Class.forName('javaposse.jobdsl.plugin.ExecuteDslScripts$LookupStrategy')
            .enumConstants.find { it.name() == 'JENKINS_ROOT' }
        if (rja != null) dslBuilder.setRemovedJobAction(rja)
        if (rva != null) dslBuilder.setRemovedViewAction(rva)
        if (ls  != null) dslBuilder.setLookupStrategy(ls)
    } catch (Throwable t) {
        println "Job DSL advanced options not set (plugin not ready): ${t.message}"
    }
    seedJob.buildersList.add(dslBuilder)
    seedJob.save()
    println "Seed job created successfully"
} else {
    println "Seed job already exists"
}

instance.save()
println "Seed job setup complete"
