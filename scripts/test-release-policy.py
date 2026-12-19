"""Approval tags may add release metadata, but cannot change the compiled product inputs."""
import importlib.util
import json
import os
from pathlib import Path
import unittest
from unittest.mock import patch

spec=importlib.util.spec_from_file_location('scanner_release',Path(__file__).with_name('release.py'))
release=importlib.util.module_from_spec(spec)
spec.loader.exec_module(release)

class ApprovalPolicy(unittest.TestCase):
    def setUp(self):
        self.source='a'*40
        self.approval='b'*40
        self.head=self.approval
        self.ref='refs/heads/main'
        self.comparison={'status':'ahead','behind_by':0,'total_commits':1,'files':[{'filename':'releases/publish.json'}]}

    def check(self):
        def gh(*args):
            if args==('api','repos/example/Scanner/git/ref/heads/main'):
                return json.dumps({'object':{'sha':self.head}})
            if args==('api',f'repos/example/Scanner/compare/{self.source}...{self.approval}'):
                return json.dumps(self.comparison)
            raise AssertionError('Unexpected API request')
        with patch.object(release,'gh',gh),patch.dict(os.environ,{'GITHUB_REPOSITORY':'example/Scanner','GITHUB_SHA':self.approval,'GITHUB_REF':self.ref}):
            return release.approval_commit({'source_commit':self.source})

    def test_release_metadata_and_test_only_changes_are_allowed(self):
        self.comparison['files']=[{'filename':name} for name in ['releases/0.18.2.3.json','docs/releasing.md','scripts/release.py','scripts/test-release-policy.py','scripts/test-install-update.ps1','.github/workflows/release.yml']]
        self.assertEqual(self.check(),self.approval)

    def test_any_product_or_build_input_change_requires_a_new_build(self):
        for name in ['patches/scanner.patch','upstream.json','packaging/setup.nsi','scripts/materialize.py','scripts/verify-package.py','.github/workflows/build.yml']:
            with self.subTest(name=name):
                self.comparison['files']=[{'filename':name}]
                with self.assertRaises(SystemExit): self.check()
        self.comparison['files']=[{'filename':'docs/renamed.patch','previous_filename':'patches/scanner.patch'}]
        with self.assertRaises(SystemExit): self.check()

    def test_stale_or_non_main_approval_is_rejected(self):
        self.head='c'*40
        with self.assertRaises(SystemExit): self.check()
        self.head=self.approval
        self.ref='refs/heads/feature'
        with self.assertRaises(SystemExit): self.check()

    def test_divergence_and_potentially_truncated_comparisons_are_rejected(self):
        for change in [{'status':'diverged'},{'behind_by':1},{'total_commits':11},{'files':[{'filename':'releases/metadata.md'}]*300}]:
            original=dict(self.comparison)
            self.comparison.update(change)
            with self.assertRaises(SystemExit): self.check()
            self.comparison=original

if __name__=='__main__': unittest.main()
