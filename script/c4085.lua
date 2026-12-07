-- WX25-P3-004 炎転攻勢
-- あなたのルリグトラッシュにあるアーツの枚数が対戦相手より多いかぎり、このアーツの使用コストは《赤×2》減る。
-- このターン、次に対戦相手のシグニによってあなたのライフクロス１枚がクラッシュされる場合、代わりに対戦相手のライフクロス１枚をクラッシュする。
local s,id=GetID()
local function arts(p) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,p,LOCATION_LTRASH,0,nil):GetCount() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 쓰는 중인 이 아츠는 체크 존에 있어 세지 않는다(FAQ 1)
  aux.SetCostBy(e1,function(e,tp,base) if arts(tp)>arts(1-tp) then return Duel.ReduceCost(base,"{R}",2) end return base end)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このターン、次に」: 한 장만(【ダブルクラッシュ】는 1장만 바뀐다, FAQ 3). 【ランサー】도(FAQ 2). 바리어는 막지 못한다(FAQ 7)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CRUSH_SWAP)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(e2,x) return x:IsSigni() and x:GetControler()~=tp end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
