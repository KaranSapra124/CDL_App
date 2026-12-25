package httpapi

import (
	"net/http"
	"net/http/httptest"
	"testing"
	"time"
)

func TestTimeoutExceptModuleVideoUploads(t *testing.T) {
	handler := timeoutExceptModuleVideoUploads(10 * time.Millisecond)(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		select {
		case <-time.After(30 * time.Millisecond):
			w.WriteHeader(http.StatusNoContent)
		case <-r.Context().Done():
		}
	}))

	tests := []struct {
		name   string
		method string
		path   string
		want   int
	}{
		{
			name:   "video upload is not cut off",
			method: http.MethodPost,
			path:   "/api/admin/modules/123/video",
			want:   http.StatusNoContent,
		},
		{
			name:   "other requests retain timeout",
			method: http.MethodPost,
			path:   "/api/admin/modules/123",
			want:   http.StatusGatewayTimeout,
		},
		{
			name:   "non-post video path retains timeout",
			method: http.MethodGet,
			path:   "/api/admin/modules/123/video",
			want:   http.StatusGatewayTimeout,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			recorder := httptest.NewRecorder()
			request := httptest.NewRequest(tt.method, tt.path, nil)
			handler.ServeHTTP(recorder, request)
			if recorder.Code != tt.want {
				t.Fatalf("status = %d, want %d", recorder.Code, tt.want)
			}
		})
	}
}
