# License LGPL-3.0 or later (http://www.gnu.org/licenses/lgpl.html)
from odoo.tests import TransactionCase

from odoo.addons.queue_job.delay import group


class TestCancelDependents(TransactionCase):
    """Backport of OCA/queue f845b0b5: cancelling a job cancels all
    jobs that depend on it, also when other parents are not cancelled."""

    def _graph(self):
        partner = self.env["res.partner"]
        a = partner.delayable().read(["name"])
        b = partner.delayable().read(["name"])
        c = partner.delayable().read(["name"])
        d = partner.delayable().read(["name"])
        group(a, b).on_done(c.on_done(d)).delay()
        return {
            name: self.env["queue.job"].search([("uuid", "=", delayable._generated_job.uuid)])
            for name, delayable in (("a", a), ("b", b), ("c", c), ("d", d))
        }

    def test_cancel_parent_cancels_all_descendants(self):
        jobs = self._graph()
        self.assertEqual(jobs["c"].state, "wait_dependencies")
        # b is done, a is cancelled: c must still be cancelled
        jobs["b"].button_done()
        jobs["a"].button_cancelled()
        self.assertEqual(jobs["a"].state, "cancelled")
        self.assertEqual(jobs["c"].state, "cancelled")
        self.assertEqual(jobs["d"].state, "cancelled")
        self.assertTrue(jobs["c"].date_cancelled)

    def test_cancel_does_not_touch_other_jobs(self):
        jobs = self._graph()
        jobs["a"].button_cancelled()
        self.assertEqual(jobs["b"].state, "pending")
