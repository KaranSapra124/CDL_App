package httpapi

import (
	"errors"
	"log"
	"net/http"
	"regexp"
	"strings"

	"creditdost/backend/internal/auth"
	"creditdost/backend/internal/portal"
)

var indianMobileRe = regexp.MustCompile(`^[6-9][0-9]{9}$`)

type mobileLoginRequest struct {
	Mobile string `json:"mobile"`
}

// studentMobileLogin signs a student in by mobile number, for the mock OTP step. It does NOT check an
// OTP, so it only exists when MOCK_OTP=true. Answers:
//   - 200 {token, profileComplete}: registered. The app opens the home page when profileComplete is true.
//   - 404 {registered:false}: no account for this number. The app shows the create-account form.
func (s *Server) studentMobileLogin(w http.ResponseWriter, r *http.Request) {
	if !s.Cfg.MockOTP {
		writeError(w, http.StatusNotFound, "not found")
		return
	}
	var req mobileLoginRequest
	if err := decodeJSON(w, r, &req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid request body")
		return
	}
	mobile := strings.TrimSpace(req.Mobile)
	if !indianMobileRe.MatchString(mobile) {
		writeError(w, http.StatusBadRequest, "enter a valid 10-digit Indian mobile number")
		return
	}
	studentID, sessionID, complete, err := s.Portal.MobileSession(r.Context(), mobile, "Student app (mock OTP)", r.RemoteAddr)
	switch {
	case errors.Is(err, portal.ErrNoAccount):
		writeJSON(w, http.StatusNotFound, map[string]any{"error": err.Error(), "registered": false})
		return
	case errors.Is(err, portal.ErrSuspended):
		writeError(w, http.StatusForbidden, err.Error())
		return
	case err != nil:
		log.Printf("mobile login: %v", err)
		writeError(w, http.StatusInternalServerError, "could not sign in")
		return
	}
	token, err := auth.IssueStudentToken(s.Cfg.JWTSecret, studentID, sessionID)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "could not sign in")
		return
	}
	http.SetCookie(w, s.studentCookie(token, int(auth.SessionTTL.Seconds())))
	writeJSON(w, http.StatusOK, map[string]any{
		"token":            token,
		"expiresInSeconds": int(auth.SessionTTL.Seconds()),
		"profileComplete":  complete,
		"registered":       true,
	})
}
