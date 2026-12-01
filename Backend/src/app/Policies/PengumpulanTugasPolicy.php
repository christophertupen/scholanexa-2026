<?php

namespace App\Policies;

class PengumpulanTugasPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik', 'guru'];
}
