<?php

namespace App\Policies;

class BiayaSekolahPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
