package main

import ("testing";"time")

func TestWatchCadence(t *testing.T) {
 last:=time.Unix(1000,0)
 if !watchDue(last,time.Time{},false) {t.Fatal("initial check")}
 if watchDue(last.Add(29*time.Minute),last,false) || !watchDue(last.Add(30*time.Minute),last,false) {t.Fatal("normal cadence")}
 if watchDue(last.Add(59*time.Minute),last,true) || !watchDue(last.Add(time.Hour),last,true) {t.Fatal("failure cooldown")}
}
