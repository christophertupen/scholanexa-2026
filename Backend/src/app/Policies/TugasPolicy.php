<?php

namespace App\Policies;

class TugasPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik', 'guru'];
}
