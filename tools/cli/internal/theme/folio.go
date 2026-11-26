package theme

import (
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
)

func whoAndWhere(config string) string {
	who := map[string]string{}
	if zone, err := os.Readlink("/etc/localtime"); err == nil {
		if _, city, found := strings.Cut(zone, "zoneinfo/"); found {
			who["city"] = strings.ReplaceAll(filepath.Base(city), "_", " ")
			who["place"] = who["city"]
		}
	}
	if fields := strings.Fields(readString(filepath.Join(config, "dotfiles/place"))); len(fields) >= 2 {
		who["latitude"], who["longitude"] = fields[0], fields[1]
	}
	data, _ := json.MarshalIndent(who, "", "  ")
	return string(data)
}
