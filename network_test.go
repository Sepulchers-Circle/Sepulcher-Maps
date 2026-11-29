package main

import (
	"bytes"
	"context"
	"errors"
	"io"
	"testing"
	"time"
)

func TestNetworkDeadlines(t *testing.T) {
	for _, asset := range []bool{false, true} {
		ctx, cancel := requestContext(asset)
		want := metadataTimeout
		if asset {
			want = assetTimeout
		}
		deadline, ok := ctx.Deadline()
		cancel()
		if !ok || time.Until(deadline) > want || time.Until(deadline) < want-time.Second {
			t.Fatal("incorrect request deadline")
		}
	}
	tr := companionTransport()
	if tr.TLSHandshakeTimeout != 5*time.Second || tr.ResponseHeaderTimeout != 8*time.Second {
		t.Fatal("unexpected transport timeout")
	}
}

func TestDownloadPacing(t *testing.T) {
	input := bytes.Repeat([]byte("x"), downloadRate)
	var total time.Duration
	r := &pacedReader{source: bytes.NewReader(input), wait: func(d time.Duration) error {
		if d > time.Duration(downloadChunk)*time.Second/downloadRate {
			t.Fatal("oversized pacing chunk")
		}
		total += d
		return nil
	}}
	data, err := io.ReadAll(r)
	if err != nil || !bytes.Equal(data, input) || total < time.Second-time.Microsecond || total > time.Second {
		t.Fatal("download pacing mismatch", total, err)
	}
	ctx, cancel := context.WithCancel(context.Background())
	cancel()
	if err := waitForRead(ctx, time.Hour); !errors.Is(err, context.Canceled) {
		t.Fatal("pacing ignored cancellation", err)
	}
	r = &pacedReader{source: bytes.NewReader(input), wait: func(d time.Duration) error {
		return context.DeadlineExceeded
	}}
	if _, err := io.ReadAll(r); !errors.Is(err, context.DeadlineExceeded) {
		t.Fatal("pacing swallowed timeout", err)
	}
}
