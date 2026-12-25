package httpapi

import (
	"errors"
	"log"
	"net/http"

	"creditdost/backend/internal/casestudies"
)

// studentCaseStudies lists the published case studies for the student app.
func (s *Server) studentCaseStudies(w http.ResponseWriter, r *http.Request) {
	list, err := s.CaseStudies.List(r.Context(), true)
	if err != nil {
		log.Printf("case studies: %v", err)
		writeError(w, http.StatusInternalServerError, "could not load case studies")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"items": list})
}

// adminListCaseStudies lists every case study, drafts included.
func (s *Server) adminListCaseStudies(w http.ResponseWriter, r *http.Request) {
	list, err := s.CaseStudies.List(r.Context(), false)
	if err != nil {
		log.Printf("admin case studies: %v", err)
		writeError(w, http.StatusInternalServerError, "could not load case studies")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"items": list})
}

// adminCreateCaseStudy adds a case study.
func (s *Server) adminCreateCaseStudy(w http.ResponseWriter, r *http.Request) {
	var in casestudies.Input
	if err := decodeJSON(w, r, &in); err != nil {
		writeError(w, http.StatusBadRequest, "invalid request body")
		return
	}
	if msg := casestudies.Validate(&in); msg != "" {
		writeError(w, http.StatusBadRequest, msg)
		return
	}
	c, err := s.CaseStudies.Create(r.Context(), in)
	switch {
	case errors.Is(err, casestudies.ErrCodeTaken):
		writeError(w, http.StatusConflict, err.Error())
	case err != nil:
		log.Printf("create case study: %v", err)
		writeError(w, http.StatusInternalServerError, "could not save the case study")
	default:
		writeJSON(w, http.StatusCreated, c)
	}
}

// adminUpdateCaseStudy replaces a case study.
func (s *Server) adminUpdateCaseStudy(w http.ResponseWriter, r *http.Request) {
	id, ok := parseID(r, "id")
	if !ok {
		writeError(w, http.StatusBadRequest, "invalid case study id")
		return
	}
	var in casestudies.Input
	if err := decodeJSON(w, r, &in); err != nil {
		writeError(w, http.StatusBadRequest, "invalid request body")
		return
	}
	if msg := casestudies.Validate(&in); msg != "" {
		writeError(w, http.StatusBadRequest, msg)
		return
	}
	c, err := s.CaseStudies.Update(r.Context(), id, in)
	switch {
	case errors.Is(err, casestudies.ErrNotFound):
		writeError(w, http.StatusNotFound, err.Error())
	case errors.Is(err, casestudies.ErrCodeTaken):
		writeError(w, http.StatusConflict, err.Error())
	case err != nil:
		log.Printf("update case study: %v", err)
		writeError(w, http.StatusInternalServerError, "could not save the case study")
	default:
		writeJSON(w, http.StatusOK, c)
	}
}

// adminDeleteCaseStudy removes a case study.
func (s *Server) adminDeleteCaseStudy(w http.ResponseWriter, r *http.Request) {
	id, ok := parseID(r, "id")
	if !ok {
		writeError(w, http.StatusBadRequest, "invalid case study id")
		return
	}
	err := s.CaseStudies.Delete(r.Context(), id)
	switch {
	case errors.Is(err, casestudies.ErrNotFound):
		writeError(w, http.StatusNotFound, err.Error())
	case err != nil:
		log.Printf("delete case study: %v", err)
		writeError(w, http.StatusInternalServerError, "could not delete the case study")
	default:
		writeJSON(w, http.StatusOK, map[string]string{"status": "deleted"})
	}
}
