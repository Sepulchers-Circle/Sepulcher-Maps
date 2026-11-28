package main

import (
 "os"
 "strings"
 "testing"
)

func TestNoScheduledPolling(t *testing.T) {
 b, err := os.ReadFile("main.go")
 if err != nil {t.Fatal(err)}
 for _, bad := range []string{"time.NewTicker", "watchDue(", "flag.Bool(\"watch\"", "signal.Notify"} {
  if strings.Contains(string(b), bad) {t.Fatal("scheduled polling remains:",bad)}
 }
}
