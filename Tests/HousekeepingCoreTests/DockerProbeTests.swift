import Foundation
import Testing
@testable import HousekeepingCore

@Suite struct DockerProbeTests {
    /// Trimmed real output of `docker system df -v --format '{{json .}}'` (Docker Desktop, Dec 2026).
    let output = """
    {"Images":[
      {"Containers":"0","CreatedAt":"2026-12-15 16:59:59 +0000 WET","ID":"sha256:7c733d948dc1dd6103a145ccd3810b91040b3f29f8a54df0ff7b31235684c8a1","Repository":"fxauto-ci","Size":"1.42GB","Tag":"latest","UniqueSize":"1.217GB"},
      {"Containers":"0","CreatedAt":"2026-12-01 10:00:00 +0000 UTC","ID":"sha256:aaaabbbbccccddddeeeeffff","Repository":"<none>","Size":"10MB","Tag":"<none>","UniqueSize":"10MB"},
      {"Containers":"2","CreatedAt":"2026-12-15 16:59:59 +0000 WET","ID":"sha256:inuse","Repository":"meo-app","Size":"2GB","Tag":"latest","UniqueSize":"1GB"}],
     "Containers":[
      {"ID":"0326fd","Image":"meo-app","Names":"meo-app-1","State":"running","Status":"Up 2 days","Size":"446kB","CreatedAt":"2026-12-14 14:48:04 +0000 WET","Platform":null},
      {"ID":"9a1b2c","Image":"postgres","Names":"old-db","State":"exited","Status":"Exited (0) 3 weeks ago","Size":"12MB","CreatedAt":"2026-11-20 09:00:00 +0000 UTC","Platform":null}],
     "Volumes":[
      {"Links":"1","Name":"fxc_fx_pg","Size":"48.46MB"},
      {"Links":"0","Name":"orphan_data","Size":"273.9MB"}],
     "BuildCache":[
      {"CacheType":"frontend","Description":"pulled from docker.io/docker/dockerfile:1","ID":"c675dnts1h8y","InUse":"false","LastUsedAt":"2025-11-25 17:32:59.455949462 +0000 UTC","Size":"38.4MB"},
      {"CacheType":"regular","Description":"pulled from docker.io/library/ruby:3.4.8","ID":"layer1","InUse":"false","Shared":"false","LastUsedAt":"2025-10-01 10:00:00 +0000 UTC","Size":"100MB"},
      {"CacheType":"regular","Description":"pulled from docker.io/library/ruby:3.4.8","ID":"layer2","Parent":"layer1","InUse":"false","Shared":"false","LastUsedAt":"2025-10-02 10:00:00 +0000 UTC","Size":"50MB"},
      {"CacheType":"regular","Description":"[2/3] RUN bundle install","ID":"step1","Parent":"layer2","InUse":"false","Shared":"false","LastUsedAt":"2025-10-03 10:00:00 +0000 UTC","Size":"25MB"},
      {"CacheType":"regular","Description":"pulled from docker.io/library/alpine","ID":"base1","InUse":"false","Shared":"false","LastUsedAt":"2025-10-01 10:00:00 +0000 UTC","Size":"7MB"},
      {"CacheType":"regular","Description":"","ID":"shared1","InUse":"false","Shared":"true","LastUsedAt":"2025-11-25 17:32:59 +0000 UTC","Size":"500MB"},
      {"CacheType":"regular","Description":"","ID":"inuse1","Parent":"base1","InUse":"true","LastUsedAt":"2026-12-16 10:00:00 +0000 UTC","Size":"1GB"}]}
    """

    @Test func listsEachItemPruneWouldRemove() {
        let folder = URL(filePath: "/tmp/docker")
        let findings = DockerProbe.parse(output, folder: folder)

        #expect(findings.map(\.label) == [
            "fxauto-ci:latest", "Untagged image aaaabbbbcccc",
            "old-db (postgres), Exited (0) 3 weeks ago",
            "orphan_data",
            "pulled from docker.io/docker/dockerfile:1",
            "pulled from docker.io/library/ruby:3.4.8 (3 entries)",
            "regular shared1 (shared)",
        ])
        #expect(findings.map(\.ruleID) == ["docker.images", "docker.images", "docker.containers", "docker.volumes", "docker.build-cache", "docker.build-cache", "docker.build-cache"])
        // A row is a whole chain, removed leaves first: Docker keeps an entry while another builds on it.
        // base1 stays out: an entry on top of it is in use.
        #expect(findings[5].bytes == 175_000_000)
        #expect(findings[5].lastModified == DockerProbe.date("2025-10-03 10:00:00 +0000 UTC"))
        #expect(DockerProbe.removeArguments(findings[5])?.map(\.last) == ["id=step1", "id=layer2", "id=layer1"])
        #expect(findings[6].bytes == 500_000_000) // full size: Docker's "Reclaimable" skips shared entries
        #expect(findings[0].bytes == 1_217_000_000)
        #expect(Set(findings.map(\.id)).count == findings.count)
        #expect(findings[4].lastModified == DockerProbe.date("2025-11-25 17:32:59 +0000 UTC"))
        #expect(findings[0].lastModified != nil)
    }

    @Test func parsesDockerSizes() {
        #expect(DockerProbe.bytes("0B") == 0)
        #expect(DockerProbe.bytes("12kB") == 12_000)
        #expect(DockerProbe.bytes("300.7MB (87%)") == 300_700_000)
        #expect(DockerProbe.bytes("1.5TB") == 1_500_000_000_000)
        #expect(DockerProbe.bytes("garbage") == nil)
    }

    @Test func ignoresBrokenOutput() {
        #expect(DockerProbe.parse("not json", folder: URL(filePath: "/")).isEmpty)
        #expect(DockerProbe.parse("{\"Images\":[{\"Containers\":\"0\"}]}", folder: URL(filePath: "/")).isEmpty)
    }

    @Test func removesOnlyTheSelectedItemNeverVolumes() {
        let folder = URL(filePath: "/tmp/docker")
        func item(_ rule: String, _ id: String) -> Finding {
            Finding(ruleID: rule, url: folder.appending(path: id), bytes: 1, lastModified: nil)
        }
        #expect(DockerProbe.removeArguments(item("docker.images", "7c733d948dc1")) == [["image", "rm", "7c733d948dc1"]])
        #expect(DockerProbe.removeArguments(item("docker.containers", "9a1b2c")) == [["container", "rm", "9a1b2c"]])
        #expect(DockerProbe.removeArguments(item("docker.build-cache", "c675dnts1h8y")) == [["builder", "prune", "--all", "--force", "--filter", "id=c675dnts1h8y"]])
        #expect(DockerProbe.removeArguments(item("docker.volumes", "orphan")) == nil)
        #expect(!DockerProbe.canRemove(RuleCatalog.dockerVolumes))
        // Ids that could be read as flags or filters are refused.
        #expect(DockerProbe.removeArguments(item("docker.images", "-f")) == nil)
        #expect(DockerProbe.removeArguments(item("docker.build-cache", "a,inuse=true")) == nil)
        #expect(DockerProbe.removeArguments(item("docker.build-cache", "abc+")) == nil)
        #expect(DockerProbe.removeArguments(item("docker.build-cache", "abc+-f")) == nil)
        for parsed in DockerProbe.parse(output, folder: folder) where parsed.ruleID != "docker.volumes" {
            #expect(DockerProbe.removeArguments(parsed) != nil, "\(parsed.label ?? "")")
        }
    }

    @Test func readsOutputLargerThanThePipeBuffer() {
        let output = DockerProbe.run("/usr/bin/head", ["-c", "200000", "/dev/zero"], timeout: 5)
        #expect(output?.utf8.count == 200_000)
    }

    @Test func stopsACommandThatRunsPastTheTimeout() {
        #expect(DockerProbe.run("/bin/sleep", ["5"], timeout: 0.2) == nil)
    }

    @Test func onlyRunsTheReadOnlyCommand() {
        #expect(DockerProbe.arguments == ["system", "df", "--verbose", "--format", "{{json .}}"])
    }

    @Test func everyDockerTypeHasACatalogRule() {
        let ids = Set(RuleCatalog.builtIn.map(\.id))
        #expect(Set(DockerProbe.removeCommands.keys).union(["docker.volumes"]).isSubset(of: ids))
    }
}
