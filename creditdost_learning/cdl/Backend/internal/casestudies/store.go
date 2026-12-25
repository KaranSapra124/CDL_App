// Package casestudies stores the credit report examples the admin uploads for students.
package casestudies

import (
	"context"
	"encoding/json"
	"errors"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

var (
	ErrNotFound  = errors.New("case study not found")
	ErrCodeTaken = errors.New("a case study with this code already exists")
)

// Row is one account line in the credit report extract. Flag marks the rows that show the issue.
type Row struct {
	Account string `json:"account"`
	Status  string `json:"status"`
	Flag    bool   `json:"flag"`
}

// CaseStudy is one case study as the admin app and the student app read it.
type CaseStudy struct {
	ID          int64    `json:"id"`
	Code        string   `json:"code"`
	Issue       string   `json:"issue"`
	Title       string   `json:"title"`
	Bureau      string   `json:"bureau"`
	ScoreBefore int      `json:"scoreBefore"`
	ScoreAfter  int      `json:"scoreAfter"`
	ReportDate  string   `json:"reportDate"` // YYYY-MM-DD
	Found       string   `json:"found"`
	Result      string   `json:"result"`
	Rows        []Row    `json:"rows"`
	Steps       []string `json:"steps"`
	Published   bool     `json:"published"`
}

// Input is what the admin sends to create or replace a case study.
type Input = CaseStudy

type Store struct {
	DB *pgxpool.Pool
}

const cols = `id, code, issue, title, bureau, score_before, score_after, report_date::text,
	found, result, rows, steps, published`

type scanner interface {
	Scan(dest ...any) error
}

func scanOne(s scanner) (CaseStudy, error) {
	var c CaseStudy
	var rows, steps []byte
	if err := s.Scan(&c.ID, &c.Code, &c.Issue, &c.Title, &c.Bureau, &c.ScoreBefore, &c.ScoreAfter,
		&c.ReportDate, &c.Found, &c.Result, &rows, &steps, &c.Published); err != nil {
		return c, err
	}
	c.Rows = []Row{}
	c.Steps = []string{}
	if err := json.Unmarshal(rows, &c.Rows); err != nil {
		return c, err
	}
	if err := json.Unmarshal(steps, &c.Steps); err != nil {
		return c, err
	}
	return c, nil
}

// List returns case studies, newest report first. With publishedOnly, drafts are left out.
func (s *Store) List(ctx context.Context, publishedOnly bool) ([]CaseStudy, error) {
	rows, err := s.DB.Query(ctx, `select `+cols+` from case_studies
		where $1 = false or published
		order by report_date desc, id desc`, publishedOnly)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	list := []CaseStudy{}
	for rows.Next() {
		c, err := scanOne(rows)
		if err != nil {
			return nil, err
		}
		list = append(list, c)
	}
	return list, rows.Err()
}

// Create stores a new case study.
func (s *Store) Create(ctx context.Context, in Input) (CaseStudy, error) {
	rowsJSON, steps, err := encode(in)
	if err != nil {
		return CaseStudy{}, err
	}
	c, err := scanOne(s.DB.QueryRow(ctx, `
		insert into case_studies (code, issue, title, bureau, score_before, score_after, report_date,
		                          found, result, rows, steps, published)
		values ($1, $2, $3, $4, $5, $6, $7::date, $8, $9, $10::jsonb, $11::jsonb, $12)
		returning `+cols,
		in.Code, in.Issue, in.Title, in.Bureau, in.ScoreBefore, in.ScoreAfter, in.ReportDate,
		in.Found, in.Result, rowsJSON, steps, in.Published))
	return c, mapErr(err)
}

// Update replaces every field of a case study.
func (s *Store) Update(ctx context.Context, id int64, in Input) (CaseStudy, error) {
	rowsJSON, steps, err := encode(in)
	if err != nil {
		return CaseStudy{}, err
	}
	c, err := scanOne(s.DB.QueryRow(ctx, `
		update case_studies set code = $2, issue = $3, title = $4, bureau = $5, score_before = $6,
		       score_after = $7, report_date = $8::date, found = $9, result = $10, rows = $11::jsonb,
		       steps = $12::jsonb, published = $13, updated_at = now()
		where id = $1
		returning `+cols,
		id, in.Code, in.Issue, in.Title, in.Bureau, in.ScoreBefore, in.ScoreAfter, in.ReportDate,
		in.Found, in.Result, rowsJSON, steps, in.Published))
	if errors.Is(err, pgx.ErrNoRows) {
		return CaseStudy{}, ErrNotFound
	}
	return c, mapErr(err)
}

// Delete removes a case study.
func (s *Store) Delete(ctx context.Context, id int64) error {
	tag, err := s.DB.Exec(ctx, `delete from case_studies where id = $1`, id)
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return ErrNotFound
	}
	return nil
}

func encode(in Input) (rowsJSON, stepsJSON []byte, err error) {
	if rowsJSON, err = json.Marshal(in.Rows); err != nil {
		return nil, nil, err
	}
	if stepsJSON, err = json.Marshal(in.Steps); err != nil {
		return nil, nil, err
	}
	return rowsJSON, stepsJSON, nil
}

func mapErr(err error) error {
	var pgErr *pgconn.PgError
	if errors.As(err, &pgErr) && pgErr.Code == "23505" {
		return ErrCodeTaken
	}
	return err
}

// Validate trims the input and checks every field. It returns a message the admin can act on.
func Validate(in *Input) string {
	in.Code = strings.TrimSpace(in.Code)
	in.Issue = strings.TrimSpace(in.Issue)
	in.Title = strings.TrimSpace(in.Title)
	in.Bureau = strings.TrimSpace(in.Bureau)
	in.Found = strings.TrimSpace(in.Found)
	in.Result = strings.TrimSpace(in.Result)
	switch {
	case in.Code == "" || len(in.Code) > 30:
		return "code is required (up to 30 characters)"
	case in.Issue == "" || in.Title == "" || in.Bureau == "":
		return "issue, title and bureau are required"
	case len(in.Issue) > 200 || len(in.Title) > 200 || len(in.Bureau) > 200:
		return "issue, title and bureau must be at most 200 characters"
	case in.ScoreBefore < 300 || in.ScoreBefore > 900 || in.ScoreAfter < 300 || in.ScoreAfter > 900:
		return "scores must be between 300 and 900"
	case len(in.Found) > 2000 || len(in.Result) > 2000:
		return "what was wrong and the result must be at most 2000 characters"
	}
	if _, err := time.Parse("2006-01-02", in.ReportDate); err != nil {
		return "report date must be a valid date"
	}
	if len(in.Rows) == 0 || len(in.Rows) > 20 {
		return "add between 1 and 20 report rows"
	}
	for i := range in.Rows {
		in.Rows[i].Account = strings.TrimSpace(in.Rows[i].Account)
		in.Rows[i].Status = strings.TrimSpace(in.Rows[i].Status)
		if in.Rows[i].Account == "" || in.Rows[i].Status == "" || len(in.Rows[i].Account) > 200 || len(in.Rows[i].Status) > 200 {
			return "every report row needs an account and a status (at most 200 characters each)"
		}
	}
	if len(in.Steps) == 0 || len(in.Steps) > 10 {
		return "add between 1 and 10 fix steps"
	}
	for i := range in.Steps {
		in.Steps[i] = strings.TrimSpace(in.Steps[i])
		if in.Steps[i] == "" || len(in.Steps[i]) > 300 {
			return "every fix step needs text (at most 300 characters)"
		}
	}
	return ""
}
