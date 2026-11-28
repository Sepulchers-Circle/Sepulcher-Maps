package main

import (
	"encoding/json"
	"errors"
	"strings"
	"testing"
)

func TestStaticReleaseFeed(t *testing.T) {
	a := asset{Name:"SepulcherMaps-v0.1.3-alpha.11.zip",URL:"https://github.com/"+repo+"/releases/download/v0.1.3-alpha.11/SepulcherMaps-v0.1.3-alpha.11.zip",Digest:"sha256:"+strings.Repeat("a",64),Size:123}
	c := asset{Name:"Sepulchers-Circle-Update-Companion-v0.4.1-Linux-x64",URL:"https://github.com/"+repo+"/releases/download/companion-v0.4.1/Sepulchers-Circle-Update-Companion-v0.4.1-Linux-x64",Digest:"sha256:"+strings.Repeat("b",64),Size:456}
	idx := releaseIndex{Schema:1,Repository:repo,Releases:[]release{{Tag:"v0.1.3-alpha.11",Pre:true,Assets:[]asset{a}},{Tag:"companion-v0.4.1",Assets:[]asset{c}}}}
	raw,_:=json.Marshal(idx)
	calls:=0
	rs,err:=fetchReleases(repo,func(u string,n int64)([]byte,error){calls++;if !strings.HasPrefix(u,"https://raw.githubusercontent.com/"){t.Fatal(u)};return raw,nil})
	if err!=nil || calls!=1 {t.Fatal(err,calls)}
	if v,_,ok:=selectRelease(rs,"development");!ok || v.text!="0.1.3-alpha.11"{t.Fatal(v,ok)}
	if _,_,ok:=selectRelease(rs,"stable");ok{t.Fatal("prerelease in stable")}
	if v,_,ok:=selectCompanion(rs);!ok || v.text!="0.4.1"{t.Fatal(v,ok)}
	idx.Releases[0].Assets[0].Digest=""
	bad,_:=json.Marshal(idx)
	if _,err:=decodeReleaseIndex(bad,repo);err==nil{t.Fatal("accepted missing digest")}
	idx.Releases[0].Assets[0]=a
	idx.Releases[0].Assets[0].URL="https://example.com/file"
	bad,_=json.Marshal(idx)
	if _,err:=decodeReleaseIndex(bad,repo);err==nil{t.Fatal("accepted off-repo URL")}
}
func TestReleaseFeedFallback(t *testing.T){
	calls:=0
	_,err:=fetchReleases(repo,func(u string,n int64)([]byte,error){calls++;if calls==1{return nil,&httpStatusError{code:404}};return []byte("[]"),nil})
	if err!=nil || calls!=2{t.Fatal(err,calls)}
	calls=0
	_,err=fetchReleases(repo,func(u string,n int64)([]byte,error){calls++;return nil,&httpStatusError{code:403,host:"raw.githubusercontent.com"}})
	if err==nil || calls!=1{t.Fatal(err,calls)}
	calls=0
	_,err=fetchReleases(repo,func(u string,n int64)([]byte,error){calls++;return []byte("broken"),nil})
	if err==nil || calls!=1{t.Fatal(err,calls)}
	if !strings.Contains((&httpStatusError{code:403,host:"api.github.com",remaining:"0",reset:"1800000000"}).Error(),"rate limit"){t.Fatal("missing rate limit detail")}
	if strings.Contains((&httpStatusError{code:403,host:"api.github.com"}).Error(),"rate limit"){t.Fatal("guessed rate limit")}
	_,err=fetchReleases("other/repo",func(u string,n int64)([]byte,error){return nil,errors.New("unexpected")})
	if err==nil{t.Fatal("accepted unregistered owner")}
}
