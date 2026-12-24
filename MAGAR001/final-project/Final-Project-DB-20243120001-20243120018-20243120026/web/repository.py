from __future__ import annotations

from db import query_all, query_one

CYCLE_SELECT = """
SELECT c.cycle_id, c.scholarship_id, c.term_id, c.quota, c.award_amount,
       c.min_gpa, c.min_credits, c.max_family_income, c.open_date, c.deadline, c.status,
       sc.scholarship_code, sc.scholarship_name, sc.sponsor, sc.description,
       cat.category_name, t.term_name,
       (SELECT COUNT(*) FROM application a WHERE a.cycle_id = c.cycle_id) AS applications_count,
       (SELECT COUNT(*) FROM application a
          WHERE a.cycle_id = c.cycle_id AND a.status = 'under_review') AS under_review_count,
       (SELECT COUNT(*) FROM award aw
          WHERE aw.cycle_id = c.cycle_id AND aw.status <> 'cancelled') AS awards_count,
       (SELECT COALESCE(SUM(aw.amount), 0) FROM award aw
          WHERE aw.cycle_id = c.cycle_id AND aw.status <> 'cancelled') AS awarded_total
  FROM scholarship_cycle c
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
  JOIN scholarship_category cat ON cat.category_id = sc.category_id
  JOIN academic_term t ON t.term_id = c.term_id
"""

ACTIVE_STATUSES = ("reviewing", "closed", "open", "draft")
PAST_STATUSES = ("completed", "cancelled")


def list_cycles(statuses=None, recent_first=True):
    sql = CYCLE_SELECT
    params = []
    if statuses:
        placeholders = ", ".join(["%s"] * len(statuses))
        sql += f" WHERE c.status IN ({placeholders})"
        params.extend(statuses)
    if recent_first:
        sql += (
            " ORDER BY FIELD(c.status, 'reviewing', 'closed', 'open', 'draft',"
            " 'completed', 'cancelled'), c.cycle_id DESC"
        )
    else:
        sql += " ORDER BY c.cycle_id ASC"
    return query_all(sql, params)


def get_cycle(cycle_id):
    return query_one(CYCLE_SELECT + " WHERE c.cycle_id = %s", (cycle_id,))


def list_criteria(cycle_id):
    return query_all(
        "SELECT criterion_id, cycle_id, criterion_name, weight, max_score"
        " FROM cycle_criterion WHERE cycle_id = %s ORDER BY criterion_id",
        (cycle_id,),
    )


def weighted_totals(review_ids):
    """Map review_id -> weighted total out of 100 for the given reviews."""
    ids = [int(r) for r in review_ids if r is not None]
    if not ids:
        return {}
    placeholders = ", ".join(["%s"] * len(ids))
    rows = query_all(
        f"""SELECT r.review_id,
                   ROUND(SUM(rs.score / cc.max_score * cc.weight) * 100 / SUM(cc.weight), 2) AS total
              FROM review r
              JOIN review_score rs ON rs.review_id = r.review_id
              JOIN cycle_criterion cc ON cc.criterion_id = rs.criterion_id
             WHERE r.review_id IN ({placeholders})
             GROUP BY r.review_id""",
        ids,
    )
    return {int(row["review_id"]): row["total"] for row in rows}


def own_applications(student_id):
    return query_all(
        """SELECT a.application_id, a.cycle_id, a.status, a.family_income, a.submitted_at,
                  a.statement, sc.scholarship_name, sc.scholarship_code, t.term_name,
                  c.deadline, c.award_amount AS cycle_amount, c.quota,
                  aw.award_id, aw.amount, aw.status AS award_status, aw.rank_no
             FROM application a
             JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
             JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
             JOIN academic_term t ON t.term_id = c.term_id
             LEFT JOIN award aw ON aw.application_id = a.application_id
            WHERE a.student_id = %s
            ORDER BY a.submitted_at DESC, a.application_id DESC""",
        (student_id,),
    )


def student_profile(student_id):
    return query_one(
        """SELECT s.student_id, s.full_name, s.email, s.phone, s.enrollment_year,
                  s.status AS student_status, d.dept_name, d.dept_code, f.faculty_name,
                  g.cgpa, g.credits_earned
             FROM student s
             JOIN department d ON d.dept_id = s.dept_id
             JOIN faculty f ON f.faculty_id = d.faculty_id
             JOIN v_student_gpa g ON g.student_id = s.student_id
            WHERE s.student_id = %s""",
        (student_id,),
    )


def open_cycles_for_student(student_id):
    return query_all(
        """SELECT oc.*,
                  (SELECT COUNT(*) FROM application a
                    WHERE a.student_id = %s AND a.cycle_id = oc.cycle_id) AS applied
             FROM v_open_cycles oc
            ORDER BY oc.deadline""",
        (student_id,),
    )
