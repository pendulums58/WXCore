-- SPDi07-01 頂点へ一歩　ヒラナ
-- 【チーム】＜No Limit＞
-- 【チーム常】：アタックしているあなたのシグニのパワーを＋2000する。
-- 【出】：カードを１枚引き、【エナチャージ１】をする。
-- 【起】《ゲーム１回》《赤×0》：ターン終了時まで、このルリグは「【自】：このルリグがアタックしたとき、あなたのアップ状態のレベル２のルリグ２体をダウンしてもよい。そうした場合、対戦相手が《ガードアイコン》を持つカードを１枚捨てないかぎり、対戦相手にダメージを与える。」を得る。
local s,id=GetID()
s.team="No Limit"
function s.initial_effect(c)
  -- [の間] 【チーム常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetCondition(function(e) return Duel.IsTeam(e:GetHandlerPlayer(),s.team) end)
  e1:SetTarget(function(e,x) return x:IsSigni() and x==Duel.GetAttacker() end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  -- 덱이 1장이면 뽑고 에나 차지는 못 한다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [まで] ターン終了時まで 얻은 【自】. 어택과 별개의 효과 대미지(【ダブルクラッシュ】는 적용되지 않는다, FAQ 3·5)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,3))
    g:SetCode(EVENT_ATTACK)
    g:SetOperation(function(e2,tp2)
      local lv2=Duel.GetMatchingGroup(function(x) return x:IsUp() and x:GetLevel()==2 end,tp2,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
      if lv2:GetCount()<2 or not Duel.SelectYesNo(tp2) then return end
      for x in Duel.SelectCards(tp2,lv2,2,2):Iter() do Duel.Down(x) end
      local o=1-tp2
      local guard=Duel.GetMatchingGroup(function(x) return x:HasGuardIcon() end,o,LOCATION_HAND,0,nil)
      if guard:GetCount()>0 and Duel.SelectYesNo(o) then
        Duel.SendToTrash(Duel.SelectCards(o,guard,1,1),REASON_EFFECT+REASON_DISCARD)
        return
      end
      Duel.Damage(o)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e3)
end
