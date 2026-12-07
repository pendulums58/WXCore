-- WX25-P3-023 みこみこ☆さんさんおせおせ
-- 【自】《ターン２回》：あなたのシグニ１体がアタックしたとき、あなたの場に＜微菌＞のシグニがある場合、以下の２つから１つを選ぶ。①対戦相手は手札を１枚捨てる。②対戦相手は【みこみこ親衛隊】１つを得る。
-- 【起】《ゲーム１回》永遠♡不滅☆宣言《青×0》：このターンと次のターンの間、グロウフェイズ以外で対戦相手の効果１つによってカードが合計１枚以上対戦相手の手札に移動したとき、対戦相手の手札を１枚見ないで選び、捨てさせる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(2)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:IsSigni() and x:GetControler()==tp and Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_BIKIN),tp,LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    -- 여러 개 얻을 수 있다(FAQ 2)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then aux.Discard(1-tp,1) else aux.GainShinseitai(e,1-tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    -- [の間] このターンと次のターンの間 플레이어의 【自】
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetCode(EVENT_EFFECT_TO_HAND)
    e1:SetCondition(function(e2,tp2,eg,ep,ev,re,r,rp)
      return rp==1-tp2 and Duel.GetPhase()~=PHASE_GROW and eg:Filter(function(x) return x:GetOwner()==1-tp2 end,nil):GetCount()>0
    end)
    e1:SetOperation(function(e2,tp2)
      local hand=Duel.GetMatchingGroup(nil,tp2,0,LOCATION_HAND,nil)
      if hand:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp2,hand,1,1),REASON_EFFECT+REASON_DISCARD) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
