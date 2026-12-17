import Foundation
import Testing
@testable import HousekeepingCore

@Suite struct DockerProbeTests {
    /// Real output of `docker system df --format '{{json .}}'` (Docker Desktop, Dec 2026).
    let output = """
    {"Active":"17","Reclaimable":"8.861GB (26%)","Size":"33.92GB","TotalCount":"33","Type":"Images"}
    {"Active":"13","Reclaimable":"300.7MB (87%)","Size":"342.6MB","TotalCount":"21","Type":"Containers"}
    {"Active":"9","Reclaimable":"0B","Size":"972.6MB","TotalCount":"14","Type":"Local Volumes"}
    {"Active":"0","Reclaimable":"21.25GB","Size":"41.12GB","TotalCount":"285","Type":"Build Cache"}
    """

    @Test func parsesReclaimableSpacePerType() {
        let folder = URL(filePath: "/tmp/docker")
        let findings = DockerProbe.parse(output, folder: folder)

        #expect(findings.map(\.ruleID) == ["docker.images", "docker.containers", "docker.build-cache"])
        #expect(findings[0].bytes == 8_861_000_000)
        #expect(findings[0].label == "33 total, 17 in use")
        #expect(findings[2].bytes == 21_250_000_000)
    }

    @Test func parsesDockerSizes() {
        #expect(DockerProbe.bytes("0B") == 0)
        #expect(DockerProbe.bytes("12kB") == 12_000)
        #expect(DockerProbe.bytes("300.7MB (87%)") == 300_700_000)
        #expect(DockerProbe.bytes("1.5TB") == 1_500_000_000_000)
        #expect(DockerProbe.bytes("garbage") == nil)
    }

    @Test func ignoresUnknownTypesAndBrokenLines() {
        let findings = DockerProbe.parse("not json\n{\"Type\":\"Other\",\"Reclaimable\":\"1GB\",\"Active\":\"0\",\"TotalCount\":\"1\"}", folder: URL(filePath: "/"))
        #expect(findings.isEmpty)
    }

    @Test func prunesOnlyRecreatableTypesNeverVolumes() {
        #expect(!DockerProbe.canPrune(RuleCatalog.dockerVolumes))
        #expect(Set(DockerProbe.pruneArguments.keys) == ["docker.images", "docker.containers", "docker.build-cache"])
        for arguments in DockerProbe.pruneArguments.values {
            #expect(arguments[1] == "prune" && arguments.last == "--force")
            #expect(!arguments.contains("volume") && !arguments.contains("--volumes"))
        }
    }

    @Test func onlyRunsTheReadOnlyCommand() {
        #expect(DockerProbe.arguments == ["system", "df", "--format", "{{json .}}"])
    }

    @Test func everyDockerTypeHasACatalogRule() {
        let ids = Set(RuleCatalog.builtIn.map(\.id))
        #expect(Set(DockerProbe.ruleIDs.values).isSubset(of: ids))
    }
}
