package registry

import "testing"

func TestStorageRunnerForOfficialNFS(t *testing.T) {
	official := Plugin{Type: "storage", ID: "nfs", Repository: "https://github.com/integrated-recorder/storage.nfs"}
	if got, err := storageRunnerFor(official, "standard", "isolated"); err != nil || got != "isolated" {
		t.Fatalf("official NFS runner = %q, %v", got, err)
	}
	if _, err := storageRunnerFor(official, "standard", ""); err == nil {
		t.Fatal("official NFS must not fall back to the standard runner")
	}
	for _, plugin := range []Plugin{
		{Type: "source", ID: "nfs", Repository: official.Repository},
		{Type: "storage", ID: "other", Repository: official.Repository},
		{Type: "storage", ID: "nfs", Repository: "https://github.com/example/storage.nfs"},
		{Type: "storage", ID: "nfs", Repository: official.Repository + "/"},
	} {
		if got, err := storageRunnerFor(plugin, "standard", "isolated"); err != nil || got != "standard" {
			t.Fatalf("unexpected runner for %#v: %q, %v", plugin, got, err)
		}
	}
}
